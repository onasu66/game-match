import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../models/models.dart';

/// Shared LiveKit room wiring for host broadcast and viewer watch screens.
mixin LiveRoomController<T extends StatefulWidget> on State<T> {
  Room? room;
  EventsListener<RoomEvent>? listener;
  final List<LiveChatMessage> chat = [];
  final List<ReactionBurst> reactions = [];
  String? roomError;
  bool connecting = true;

  Future<void> connectRoom({
    required String url,
    required String token,
    required bool asHost,
    required String localName,
    required String localId,
  }) async {
    setState(() {
      connecting = true;
      roomError = null;
    });
    try {
      final next = Room(
        roomOptions: RoomOptions(
          adaptiveStream: true,
          dynacast: true,
          defaultAudioPublishOptions: const AudioPublishOptions(
            name: 'microphone',
          ),
          defaultCameraCaptureOptions: const CameraCaptureOptions(
            maxFrameRate: 30,
          ),
        ),
      );
      final nextListener = next.createListener();
      nextListener
        ..on<DataReceivedEvent>((event) => _onData(event))
        ..on<RoomDisconnectedEvent>((event) {
          if (!mounted) return;
          setState(() {
            roomError = event.reason != null
                ? '配信から切断されました (${event.reason})'
                : '配信から切断されました';
          });
        });

      await next.connect(
        url,
        token,
        connectOptions: const ConnectOptions(autoSubscribe: true),
      );

      if (asHost) {
        await next.localParticipant?.setCameraEnabled(true);
        await next.localParticipant?.setMicrophoneEnabled(true);
      } else {
        await next.localParticipant?.setCameraEnabled(false);
        await next.localParticipant?.setMicrophoneEnabled(false);
      }

      if (!mounted) {
        await nextListener.dispose();
        await next.disconnect();
        await next.dispose();
        return;
      }

      setState(() {
        room = next;
        listener = nextListener;
        connecting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        connecting = false;
        roomError = e.toString();
      });
    }
  }

  void _onData(DataReceivedEvent event) {
    try {
      final raw = utf8.decode(event.data);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final type = json['type'] as String? ?? '';
      final name = json['senderName'] as String? ?? 'anon';
      if (type == 'chat') {
        final text = (json['text'] as String? ?? '').trim();
        if (text.isEmpty) return;
        setState(() {
          chat.add(
            LiveChatMessage(
              senderId: json['senderId'] as String? ?? '',
              senderName: name,
              text: text,
              at: DateTime.now(),
            ),
          );
          if (chat.length > 80) chat.removeRange(0, chat.length - 80);
        });
      } else if (type == 'reaction') {
        final emoji = json['emoji'] as String? ?? '❤️';
        setState(() {
          reactions.add(
            ReactionBurst(
              emoji: emoji,
              senderName: name,
              at: DateTime.now(),
            ),
          );
          if (reactions.length > 24) {
            reactions.removeRange(0, reactions.length - 24);
          }
        });
      }
    } catch (_) {
      // Ignore malformed data packets.
    }
  }

  Future<void> sendChat({
    required String text,
    required String senderId,
    required String senderName,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final payload = utf8.encode(
      jsonEncode({
        'type': 'chat',
        'text': trimmed,
        'senderId': senderId,
        'senderName': senderName,
      }),
    );
    await room?.localParticipant?.publishData(
      payload,
      reliable: true,
    );
    setState(() {
      chat.add(
        LiveChatMessage(
          senderId: senderId,
          senderName: senderName,
          text: trimmed,
          at: DateTime.now(),
        ),
      );
    });
  }

  Future<void> sendReaction({
    required String emoji,
    required String senderId,
    required String senderName,
  }) async {
    final payload = utf8.encode(
      jsonEncode({
        'type': 'reaction',
        'emoji': emoji,
        'senderId': senderId,
        'senderName': senderName,
      }),
    );
    await room?.localParticipant?.publishData(
      payload,
      reliable: false,
    );
    setState(() {
      reactions.add(
        ReactionBurst(
          emoji: emoji,
          senderName: senderName,
          at: DateTime.now(),
        ),
      );
    });
  }

  Future<void> disposeRoom() async {
    await listener?.dispose();
    listener = null;
    final current = room;
    room = null;
    if (current != null) {
      await current.disconnect();
      await current.dispose();
    }
  }

  VideoTrack? findPrimaryVideoTrack({required bool preferLocal}) {
    final current = room;
    if (current == null) return null;
    if (preferLocal) {
      for (final pub in current.localParticipant?.videoTrackPublications ?? []) {
        final track = pub.track;
        if (track is VideoTrack && !pub.muted) return track;
      }
    }
    for (final participant in current.remoteParticipants.values) {
      for (final pub in participant.videoTrackPublications) {
        final track = pub.track;
        if (track is VideoTrack && !pub.muted) return track;
      }
    }
    if (!preferLocal) {
      for (final pub in current.localParticipant?.videoTrackPublications ?? []) {
        final track = pub.track;
        if (track is VideoTrack && !pub.muted) return track;
      }
    }
    return null;
  }
}

/// Lightweight chat + reaction panel shared by host/viewer.
class LiveChatPanel extends StatelessWidget {
  const LiveChatPanel({
    super.key,
    required this.messages,
    required this.reactions,
    required this.controller,
    required this.onSend,
    required this.onReact,
    this.compact = false,
  });

  final List<LiveChatMessage> messages;
  final List<ReactionBurst> reactions;
  final TextEditingController controller;
  final VoidCallback onSend;
  final ValueChanged<String> onReact;
  final bool compact;

  static const reactionEmojis = ['❤️', '🔥', '👏', '😂', '🎉'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: compact ? 28 : 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final emoji in reactionEmojis)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(emoji, style: const TextStyle(fontSize: 18)),
                    onPressed: () => onReact(emoji),
                  ),
                ),
              ...reactions.reversed.take(6).map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Chip(
                        label: Text('${r.emoji} ${r.senderName}'),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            reverse: true,
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[messages.length - 1 - index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${msg.senderName}: ',
                        style: text.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(text: msg.text, style: text.bodyMedium),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'チャット…',
                  isDense: true,
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: onSend,
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ],
    );
  }
}

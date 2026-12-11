import 'dart:async';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../services/session.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';
import 'live_room_mixin.dart';

class WatchScreen extends StatefulWidget {
  const WatchScreen({super.key, required this.credentials});

  final LiveCredentials credentials;

  @override
  State<WatchScreen> createState() => _WatchScreenState();
}

class _WatchScreenState extends State<WatchScreen> with LiveRoomController {
  final _chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  @override
  void dispose() {
    _chatCtrl.dispose();
    unawaited(disposeRoom());
    super.dispose();
  }

  Future<void> _boot() async {
    final user = context.read<SessionController>().user;
    await connectRoom(
      url: widget.credentials.url,
      token: widget.credentials.token,
      asHost: false,
      localId: user?.id ?? widget.credentials.identity,
      localName: user?.displayName ?? '視聴者',
    );
    listener
      ?..on<TrackSubscribedEvent>((_) {
        if (mounted) setState(() {});
      })
      ..on<TrackUnsubscribedEvent>((_) {
        if (mounted) setState(() {});
      })
      ..on<ParticipantConnectedEvent>((_) {
        if (mounted) setState(() {});
      })
      ..on<ParticipantDisconnectedEvent>((_) {
        if (mounted) setState(() {});
      });
  }

  Future<void> _leave() async {
    await disposeRoom();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().user;
    final video = findPrimaryVideoTrack(preferLocal: false);

    return Scaffold(
      body: AtmosphereBackground(
        asset: ScreenAssets.callAtmosphere,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: _leave,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.credentials.stream.title,
                            style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            widget.credentials.stream.hostDisplayName,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: AppColors.cyanDeep,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lemon,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outline, width: 2),
                      ),
                      child: const Text(
                        'WATCH',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 3,
                  child: connecting
                      ? const Center(child: CircularProgressIndicator())
                      : roomError != null && room == null
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(roomError!, textAlign: TextAlign.center),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: _boot,
                                    child: const Text('再接続'),
                                  ),
                                  TextButton(
                                    onPressed: _leave,
                                    child: const Text('戻る'),
                                  ),
                                ],
                              ),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.ink,
                                  border: Border.all(
                                    color: AppColors.outline,
                                    width: 2.5,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: video == null
                                    ? const Center(
                                        child: Text(
                                          '配信映像を待っています…',
                                          style:
                                              TextStyle(color: AppColors.white),
                                        ),
                                      )
                                    : VideoTrackRenderer(
                                        video,
                                        fit: VideoViewFit.cover,
                                      ),
                              ),
                            ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  flex: 2,
                  child: LiveChatPanel(
                    messages: chat,
                    reactions: reactions,
                    controller: _chatCtrl,
                    onSend: () {
                      final name = user?.displayName ?? '視聴者';
                      final id = user?.id ?? widget.credentials.identity;
                      unawaited(
                        sendChat(
                          text: _chatCtrl.text,
                          senderId: id,
                          senderName: name,
                        ),
                      );
                      _chatCtrl.clear();
                    },
                    onReact: (emoji) {
                      final name = user?.displayName ?? '視聴者';
                      final id = user?.id ?? widget.credentials.identity;
                      unawaited(
                        sendReaction(
                          emoji: emoji,
                          senderId: id,
                          senderName: name,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

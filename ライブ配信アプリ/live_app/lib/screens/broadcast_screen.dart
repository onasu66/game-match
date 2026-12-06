import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';
import 'live_room_mixin.dart';

class BroadcastScreen extends StatefulWidget {
  const BroadcastScreen({super.key, required this.credentials});

  final LiveCredentials credentials;

  @override
  State<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends State<BroadcastScreen>
    with LiveRoomController {
  final _chatCtrl = TextEditingController();
  bool _camOn = true;
  bool _micOn = true;
  bool _ending = false;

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
    if (!kIsWeb) {
      await Permission.camera.request();
      await Permission.microphone.request();
    }
    if (!mounted) return;
    final user = context.read<SessionController>().user;
    await connectRoom(
      url: widget.credentials.url,
      token: widget.credentials.token,
      asHost: true,
      localId: user?.id ?? widget.credentials.identity,
      localName: user?.displayName ?? '配信者',
    );
    listener
      ?..on<TrackPublishedEvent>((_) {
        if (mounted) setState(() {});
      })
      ..on<TrackUnpublishedEvent>((_) {
        if (mounted) setState(() {});
      })
      ..on<TrackMutedEvent>((_) {
        if (mounted) setState(() {});
      })
      ..on<TrackUnmutedEvent>((_) {
        if (mounted) setState(() {});
      });
  }

  Future<void> _toggleCam() async {
    final next = !_camOn;
    await room?.localParticipant?.setCameraEnabled(next);
    if (mounted) setState(() => _camOn = next);
  }

  Future<void> _toggleMic() async {
    final next = !_micOn;
    await room?.localParticipant?.setMicrophoneEnabled(next);
    if (mounted) setState(() => _micOn = next);
  }

  Future<void> _end() async {
    if (_ending) return;
    setState(() => _ending = true);
    try {
      await context
          .read<SessionController>()
          .api
          .endLiveStream(widget.credentials.stream.id);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
    await disposeRoom();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().user;
    final video = findPrimaryVideoTrack(preferLocal: true);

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BrandWordmark(
                            align: TextAlign.left,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            widget.credentials.stream.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.magentaDeep),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                        color: AppColors.magenta,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outline, width: 2),
                      ),
                      child: const Text(
                        'ON AIR',
                        style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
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
                                          'カメラ準備中…',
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
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: room == null ? null : _toggleCam,
                        icon: Icon(_camOn ? Icons.videocam : Icons.videocam_off),
                        label: Text(_camOn ? 'カメラON' : 'カメラOFF'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: room == null ? null : _toggleMic,
                        icon: Icon(_micOn ? Icons.mic : Icons.mic_off),
                        label: Text(_micOn ? 'マイクON' : 'マイクOFF'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.error,
                        ),
                        onPressed: _ending ? null : _end,
                        icon: const Icon(Icons.stop),
                        label: Text(_ending ? '終了中…' : '終了'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  flex: 2,
                  child: LiveChatPanel(
                    messages: chat,
                    reactions: reactions,
                    controller: _chatCtrl,
                    onSend: () {
                      final name = user?.displayName ?? '配信者';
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
                      final name = user?.displayName ?? '配信者';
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

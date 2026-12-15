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
import '../ui/call_chat.dart';
import '../ui/call_controls.dart';
import '../ui/call_members.dart';
import '../ui/game_context.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';

/// Voice room for a listing. Mic starts muted / unpublished (optional).
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.listingId,
    required this.gameTitle,
    this.rankNote = '',
    this.initialStatus = 'open',
  });

  final String listingId;
  final String gameTitle;
  final String rankNote;
  final String initialStatus;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Room? _room;
  EventsListener<RoomEvent>? _listener;
  String? _error;
  bool _connecting = true;
  bool _micEnabled = false;
  bool _speakerOn = true;
  bool _togglingMic = false;
  bool _togglingSpeaker = false;
  List<RemoteParticipant> _remotes = const [];
  final Set<String> _speakingIds = {};
  String _rankNote = '';
  String _status = 'open';
  String? _hostId;
  bool _statusBusy = false;
  final List<CallChatMessage> _chat = [];

  @override
  void initState() {
    super.initState();
    _rankNote = widget.rankNote;
    _status = widget.initialStatus;
    unawaited(_connect());
  }

  void _applyListingContext(CallCredentials creds) {
    final ctx = creds.listing;
    if (ctx == null) return;
    _rankNote = ctx.rankNote.isNotEmpty ? ctx.rankNote : _rankNote;
    _status = ctx.status;
    _hostId = ctx.hostId;
  }

  @override
  void dispose() {
    unawaited(_cleanup());
    super.dispose();
  }

  Future<void> _cleanup() async {
    await _listener?.dispose();
    _listener = null;
    final room = _room;
    _room = null;
    if (room != null) {
      await room.disconnect();
      await room.dispose();
    }
  }

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      final creds = await context
          .read<SessionController>()
          .api
          .callToken(widget.listingId);

      // Mic is optional — only request permission if the platform needs it later.
      // We still create the room without publishing audio by default.
      if (!kIsWeb) {
        // Best-effort; denial still allows listen-only join.
        await Permission.microphone.request();
      }

      final room = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
          defaultAudioPublishOptions: AudioPublishOptions(
            name: 'microphone',
          ),
        ),
      );
      final listener = room.createListener();
      listener
        ..on<ParticipantConnectedEvent>((_) => _syncParticipants())
        ..on<ParticipantDisconnectedEvent>((_) => _syncParticipants())
        ..on<TrackMutedEvent>((_) => _syncParticipants())
        ..on<TrackUnmutedEvent>((_) => _syncParticipants())
        ..on<ActiveSpeakersChangedEvent>(_onActiveSpeakers)
        ..on<DataReceivedEvent>(_onDataReceived)
        ..on<RoomDisconnectedEvent>((event) {
          if (!mounted) return;
          setState(() {
            _error = event.reason != null
                ? '通話から切断されました (${event.reason})'
                : '通話から切断されました';
          });
        });

      await room.connect(
        creds.url,
        creds.token,
        connectOptions: const ConnectOptions(autoSubscribe: true),
      );

      // Join without enabling the mic (listen-only until user unmutes).
      await room.localParticipant?.setMicrophoneEnabled(false);

      // Prefer speaker on mobile; no-op / warning on desktop Linux.
      try {
        await AudioManager.instance.setSpeakerOutputPreferred(true);
      } catch (_) {
        // Platform may not support speaker routing (e.g. Linux cloud).
      }

      if (!mounted) {
        await listener.dispose();
        await room.disconnect();
        await room.dispose();
        return;
      }

      setState(() {
        _room = room;
        _listener = listener;
        _connecting = false;
        _micEnabled = false;
        _speakerOn = true;
        _remotes = room.remoteParticipants.values.toList();
        _applyListingContext(creds);
      });
      if (creds.usedFreeQuota) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('本日の無料通話枠を使用しました')),
        );
      } else if (creds.pointsSpent > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${creds.pointsSpent}pt を消費しました（残高 ${creds.pointsBalance ?? '-'}）',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = e.toString();
      });
    }
  }

  void _syncParticipants() {
    final room = _room;
    if (!mounted || room == null) return;
    setState(() {
      _remotes = room.remoteParticipants.values.toList();
    });
  }

  void _onActiveSpeakers(ActiveSpeakersChangedEvent event) {
    if (!mounted) return;
    setState(() {
      _speakingIds
        ..clear()
        ..addAll(event.speakers.map((p) => p.identity));
    });
  }

  List<CallMemberInfo> _memberInfos(String localName, String? localId) {
    final localIdentity = _room?.localParticipant?.identity ?? localId ?? 'local';
    final localMic = _micEnabled;
    final members = <CallMemberInfo>[
      CallMemberInfo(
        id: localIdentity,
        name: localName,
        isLocal: true,
        micOn: localMic,
        isSpeaking: _speakingIds.contains(localIdentity),
        isHost: _hostId != null && localId == _hostId,
      ),
      ..._remotes.map(
        (p) => CallMemberInfo(
          id: p.identity,
          name: p.name.isNotEmpty ? p.name : p.identity,
          isLocal: false,
          micOn: p.isMicrophoneEnabled(),
          isSpeaking: _speakingIds.contains(p.identity) || p.isSpeaking,
          isHost: _hostId != null && p.identity == _hostId,
        ),
      ),
    ];
    return members;
  }

  void _onDataReceived(DataReceivedEvent event) {
    if (!mounted) return;
    final participant = event.participant;
    final msg = CallChatCodec.decode(
      event.data,
      fallbackSenderId: participant?.identity,
      fallbackSenderName: participant?.name,
    );
    if (msg == null) return;
    setState(() => _chat.add(msg));
  }

  Future<void> _publishChatPayload(List<int> payload) async {
    final local = _room?.localParticipant;
    if (local == null) return;
    await local.publishData(
      payload,
      reliable: true,
      topic: kCallChatTopic,
    );
  }

  Future<void> _sendChat(String text) async {
    final user = context.read<SessionController>().user;
    final senderId = user?.id ?? 'local';
    final senderName = user?.displayName ?? '自分';
    final payload = CallChatCodec.encodeChat(
      text: text,
      senderId: senderId,
      senderName: senderName,
    );
    final localMsg = CallChatCodec.decode(
      payload,
      isLocal: true,
    );
    if (localMsg != null) {
      setState(() => _chat.add(localMsg));
    }
    try {
      await _publishChatPayload(payload);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('チャット送信に失敗: $e')),
        );
      }
    }
  }

  Future<void> _sendStamp(String stampId) async {
    final user = context.read<SessionController>().user;
    final senderId = user?.id ?? 'local';
    final senderName = user?.displayName ?? '自分';
    final payload = CallChatCodec.encodeStamp(
      stampId: stampId,
      senderId: senderId,
      senderName: senderName,
    );
    final localMsg = CallChatCodec.decode(
      payload,
      isLocal: true,
    );
    if (localMsg != null) {
      setState(() => _chat.add(localMsg));
    }
    try {
      await _publishChatPayload(payload);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('スタンプ送信に失敗: $e')),
        );
      }
    }
  }

  Future<void> _toggleMic() async {
    final participant = _room?.localParticipant;
    if (participant == null || _togglingMic) return;
    setState(() => _togglingMic = true);
    try {
      final next = !_micEnabled;
      if (next && !kIsWeb) {
        final status = await Permission.microphone.request();
        if (!status.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('マイク権限がありません（聞き取り専用のまま参加できます）'),
              ),
            );
          }
          return;
        }
      }
      await participant.setMicrophoneEnabled(next);
      if (mounted) setState(() => _micEnabled = next);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('マイク切替に失敗: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingMic = false);
    }
  }

  Future<void> _toggleSpeaker() async {
    if (_togglingSpeaker) return;
    setState(() => _togglingSpeaker = true);
    final next = !_speakerOn;
    try {
      // iOS/Android apply routing; other platforms no-op but UI still flips.
      await AudioManager.instance.setSpeakerOutputPreferred(next);
    } catch (_) {
      // Ignore — preference may be unsupported (e.g. Linux cloud).
    }
    if (mounted) {
      setState(() {
        _speakerOn = next;
        _togglingSpeaker = false;
      });
    }
  }

  Future<void> _leave() async {
    final ok = await confirmLeaveCall(context);
    if (!ok || !mounted) return;
    await _cleanup();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _leaveImmediate() async {
    await _cleanup();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _setStatus(String status) async {
    if (_statusBusy) return;
    setState(() => _statusBusy = true);
    try {
      final listing = await context.read<SessionController>().api.updateListingStatus(
            listingId: widget.listingId,
            status: status,
          );
      if (mounted) setState(() => _status = listing.status);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _statusBusy = false);
    }
  }

  Future<void> _blockCallMember(CallMemberInfo member) async {
    if (member.isLocal) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${member.name} をブロック'),
        content: const Text(
          '相手の募集が一覧から消え、相互の新規参加ができなくなります。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ブロック'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<SessionController>().api.blockUser(member.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.name} をブロックしました')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final localName = session.user?.displayName ?? '自分';
    final isHost =
        session.user != null && _hostId != null && _hostId == session.user!.id;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('通話 · ${widget.gameTitle}'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
      ),
      body: AtmosphereBackground(
        asset: ScreenAssets.callAtmosphere,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: BrandWordmark(
                        align: TextAlign.left,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    MascotBadge(
                      asset: ScreenAssets.mascot,
                      size: 56,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CallGameContextBanner(
                  gameTitle: widget.gameTitle,
                  rankNote: _rankNote,
                  status: _status,
                ),
                const SizedBox(height: 8),
                Text(
                  'マイクは任意です。ミュートのまま入れます。',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.magentaDeep,
                      ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _connecting
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null && _room == null
                          ? _ErrorBody(
                              message: _error!,
                              onRetry: _connect,
                              onClose: _leaveImmediate,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_error != null) ...[
                                  Text(
                                    _error!,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                if (isHost) ...[
                                  HostStatusActions(
                                    listing: Listing(
                                      id: widget.listingId,
                                      hostId: _hostId!,
                                      hostDisplayName: '',
                                      game: widget.gameTitle,
                                      rankNote: _rankNote,
                                      slots: 0,
                                      description: '',
                                      voiceOptional: true,
                                      status: _status,
                                      createdAt: '',
                                      memberCount: 0,
                                      members: const [],
                                    ),
                                    busy: _statusBusy,
                                    onSetStatus: _setStatus,
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Expanded(
                                  child: DefaultTabController(
                                    length: 2,
                                    child: Column(
                                      children: [
                                        Material(
                                          color: AppColors.white
                                              .withValues(alpha: 0.9),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          child: const TabBar(
                                            tabs: [
                                              Tab(text: 'メンバー'),
                                              Tab(text: 'チャット'),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Expanded(
                                          child: TabBarView(
                                            children: [
                                              CallMemberList(
                                                members: _memberInfos(
                                                  localName,
                                                  session.user?.id,
                                                ),
                                                onBlock: (m) =>
                                                    _blockCallMember(m),
                                              ),
                                              CallChatPanel(
                                                messages: _chat,
                                                onSendChat: _sendChat,
                                                onSendStamp: _sendStamp,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                CallControlsBar(
                                  micEnabled: _micEnabled,
                                  speakerOn: _speakerOn,
                                  micBusy: _togglingMic,
                                  speakerBusy: _togglingSpeaker,
                                  onToggleMic: _toggleMic,
                                  onToggleSpeaker: _toggleSpeaker,
                                  onLeave: _leave,
                                ),
                              ],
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

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.message,
    required this.onRetry,
    required this.onClose,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('再接続')),
            TextButton(onPressed: onClose, child: const Text('戻る')),
          ],
        ),
      ),
    );
  }
}

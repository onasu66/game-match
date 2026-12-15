import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../ui/game_context.dart';
import '../ui/page_transitions.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';
import 'call_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({super.key, required this.listingId});

  final String listingId;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  late Future<Listing> _future;
  bool _joining = false;
  bool _statusBusy = false;
  String? _joinError;

  @override
  void initState() {
    super.initState();
    _future = context.read<SessionController>().api.listingDetail(widget.listingId);
  }

  void _reload() {
    setState(() {
      _future =
          context.read<SessionController>().api.listingDetail(widget.listingId);
      _joinError = null;
    });
  }

  Future<void> _join() async {
    setState(() {
      _joining = true;
      _joinError = null;
    });
    try {
      final listing = await context
          .read<SessionController>()
          .api
          .joinListing(widget.listingId);
      setState(() {
        _future = Future.value(listing);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('参加しました。通話ルームに入れます。'),
            action: SnackBarAction(
              label: '通話へ',
              onPressed: () => _openCall(listing),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      setState(() => _joinError = e.message);
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  void _openCall(Listing listing) {
    Navigator.of(context).push(
      slideUpRoute<void>(
        CallScreen(
          listingId: listing.id,
          gameTitle: listing.game,
          rankNote: listing.rankNote,
          initialStatus: listing.status,
        ),
      ),
    );
  }

  Future<void> _setStatus(Listing listing, String status) async {
    setState(() => _statusBusy = true);
    try {
      final updated = await context
          .read<SessionController>()
          .api
          .updateListingStatus(listingId: listing.id, status: status);
      if (!mounted) return;
      setState(() {
        _future = Future.value(updated);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ステータスを「${listingStatusLabelJa(status)}」に更新しました'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _statusBusy = false);
    }
  }

  Future<void> _rateMember(Listing listing, Member member) async {
    final me = context.read<SessionController>().user;
    if (me == null) return;
    if (!listing.members.any((m) => m.userId == me.id)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('評価するには参加が必要です')),
        );
      }
      return;
    }

    final current = listing.myScoreFor(member.userId) ?? 5;
    var selected = current;
    final score = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text('${member.displayName} を評価'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('1〜5の星で評価してください'),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final value = i + 1;
                      return IconButton(
                        onPressed: () => setLocal(() => selected = value),
                        icon: Icon(
                          value <= selected ? Icons.star : Icons.star_border,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                      );
                    }),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: const Text('送信'),
                ),
              ],
            );
          },
        );
      },
    );
    if (score == null || !mounted) return;

    try {
      await context.read<SessionController>().api.rateMember(
            listingId: listing.id,
            toUserId: member.userId,
            score: score,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.displayName} を $score で評価しました')),
      );
      _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _blockMember(Member member) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${member.displayName} をブロック'),
        content: const Text(
          '相手の募集が一覧から消え、相互の新規参加ができなくなります。'
          '解除はプロフィールのブロック一覧から行えます。',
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
      await context.read<SessionController>().api.blockUser(member.userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.displayName} をブロックしました')),
      );
      _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _reportMember(Listing listing, Member member) async {
    final me = context.read<SessionController>().user;
    if (me == null) return;
    if (!listing.members.any((m) => m.userId == me.id)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('通報するには参加が必要です')),
        );
      }
      return;
    }

    final api = context.read<SessionController>().api;
    List<ReportReason> reasons;
    try {
      reasons = await api.reportReasons();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted || reasons.isEmpty) return;

    var selectedReason = reasons.first.id;
    final commentCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text('${member.displayName} を通報'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedReason,
                      decoration: const InputDecoration(labelText: '理由'),
                      items: reasons
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text(r.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => selectedReason = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: commentCtrl,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'コメント（任意）',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('通報する'),
                ),
              ],
            );
          },
        );
      },
    );
    final comment = commentCtrl.text.trim();
    commentCtrl.dispose();
    if (submitted != true || !mounted) return;

    try {
      await api.reportMember(
        listingId: listing.id,
        reportedUserId: member.userId,
        reason: selectedReason,
        comment: comment,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('通報を受け付けました')),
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
    final me = context.watch<SessionController>().user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('募集詳細'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<Listing>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final msg = snap.error is ApiException
                ? (snap.error as ApiException).message
                : snap.error.toString();
            return ErrorRetryPanel(message: msg, onRetry: _reload);
          }
          final l = snap.data!;
          final already = me != null &&
              l.members.any((m) => m.userId == me.id);
          final text = Theme.of(context).textTheme;
          final scheme = Theme.of(context).colorScheme;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GameTileThumb(
                      asset: ScreenAssets.tileForGame(l.game),
                      size: 72,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l.game,
                                  style: text.headlineSmall,
                                ),
                              ),
                              ListingStatusChip(status: l.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Flexible(child: Text('ホスト: ${l.hostDisplayName}')),
                              if (l.hostIsPremium) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.workspace_premium,
                                  size: 18,
                                  color: scheme.primary,
                                ),
                              ],
                            ],
                          ),
                          Text('人数: ${l.memberCount}/${l.slots}'),
                          if (l.rankNote.isNotEmpty) Text('ランク: ${l.rankNote}'),
                          Text(l.voiceOptional ? 'マイク: 任意' : 'マイク: 希望あり'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (l.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(l.description),
                ),
              ],
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text('参加者', style: text.titleMedium),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                child: Text(
                  '参加者メニューから評価・通報・ブロックできます',
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: 8),
              ...l.members.map((m) {
                final isMe = me != null && m.userId == me.id;
                final myScore = l.myScoreFor(m.userId);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        m.isPremium ? Icons.workspace_premium : Icons.person,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    title: Text(
                      m.isPremium ? '${m.displayName} · Premium' : m.displayName,
                    ),
                    subtitle: Text(
                      [
                        m.userId == l.hostId ? 'ホスト' : '参加者',
                        if (myScore != null) 'あなたの評価: $myScore',
                      ].join(' · '),
                    ),
                    trailing: isMe
                        ? null
                        : PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'rate') {
                                _rateMember(l, m);
                              } else if (value == 'report') {
                                _reportMember(l, m);
                              } else if (value == 'block') {
                                _blockMember(m);
                              }
                            },
                            itemBuilder: (_) => [
                              if (already)
                                PopupMenuItem(
                                  value: 'rate',
                                  child: Text(
                                    myScore == null ? '評価する' : '評価を変更',
                                  ),
                                ),
                              if (already)
                                const PopupMenuItem(
                                  value: 'report',
                                  child: Text('通報する'),
                                ),
                              const PopupMenuItem(
                                value: 'block',
                                child: Text('ブロック'),
                              ),
                            ],
                          ),
                  ),
                );
              }),
              if (_joinError != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _joinError!,
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              ],
              if (me != null && me.id == l.hostId) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: HostStatusActions(
                    listing: l,
                    busy: _statusBusy,
                    onSetStatus: (status) => _setStatus(l, status),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                child: !already
                    ? FilledButton(
                        onPressed: _joining || l.status == 'closed'
                            ? null
                            : _join,
                        child: Text(
                          l.status == 'closed'
                              ? '終了した募集です'
                              : (_joining ? '参加中…' : 'この募集に参加'),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'すでに参加しています',
                            style: text.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: l.status == 'closed'
                                ? null
                                : () => _openCall(l),
                            icon: const Icon(Icons.headset_mic),
                            label: const Text('通話ルームに入る'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'マイクなしでも参加できます。入室後にミュート解除できます。',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

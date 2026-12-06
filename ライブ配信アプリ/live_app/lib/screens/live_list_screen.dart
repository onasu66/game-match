import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';
import 'broadcast_screen.dart';
import 'watch_screen.dart';

class LiveListScreen extends StatefulWidget {
  const LiveListScreen({super.key});

  @override
  State<LiveListScreen> createState() => _LiveListScreenState();
}

class _LiveListScreenState extends State<LiveListScreen> {
  List<LiveStream> _streams = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final streams =
          await context.read<SessionController>().api.listLiveStreams();
      if (!mounted) return;
      setState(() {
        _streams = streams;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _startBroadcast() async {
    final titleCtrl = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('配信を開始'),
          content: TextField(
            controller: titleCtrl,
            autofocus: true,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'タイトル',
              hintText: '今からランク配信！',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, titleCtrl.text.trim()),
              child: const Text('開始'),
            ),
          ],
        );
      },
    );
    titleCtrl.dispose();
    if (title == null || title.isEmpty || !mounted) return;

    try {
      final creds = await context
          .read<SessionController>()
          .api
          .startLiveStream(title: title);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BroadcastScreen(credentials: creds),
        ),
      );
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openWatch(LiveStream stream) async {
    try {
      final creds =
          await context.read<SessionController>().api.viewerToken(stream.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WatchScreen(credentials: creds),
        ),
      );
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startBroadcast,
        icon: const Icon(Icons.videocam),
        label: const Text('配信する'),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: ScreenHeroBanner(
                asset: ScreenAssets.homeHero,
                height: 188,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BrandWordmark(
                            align: TextAlign.left,
                            style: text.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'いま配信中のルーム',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.magentaDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'ログアウト',
                      onPressed: () => session.logout(),
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _reload,
                          child: const Text('再読み込み'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_streams.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateArt(
                  asset: ScreenAssets.listingsEmpty,
                  mascotAsset: ScreenAssets.mascot,
                  title: '配信はまだないよ',
                  message: '「配信する」からカメラ付きライブを始めよう。',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                sliver: SliverList.builder(
                  itemCount: _streams.length,
                  itemBuilder: (context, index) {
                    final stream = _streams[index];
                    return StaggeredAppear(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Material(
                          color: AppColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: const BorderSide(
                              color: AppColors.outline,
                              width: 2.5,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _openWatch(stream),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: AppColors.magenta,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.outline,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.live_tv,
                                      color: AppColors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stream.title,
                                          style: text.titleMedium,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          stream.hostDisplayName,
                                          style: text.bodyMedium?.copyWith(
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
                                      border: Border.all(
                                        color: AppColors.outline,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      'LIVE',
                                      style: text.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

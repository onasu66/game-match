import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../ui/game_context.dart';
import '../ui/page_transitions.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';
import 'create_listing_screen.dart';
import 'listing_detail_screen.dart';
import 'profile_screen.dart';

class ListingsScreen extends StatefulWidget {
  const ListingsScreen({super.key});

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> {
  String? _filterGame;
  late Future<List<Listing>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Listing>> _load() {
    return context.read<SessionController>().api.listings(game: _filterGame);
  }

  void _reload() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            bounceFadeRoute(const CreateListingScreen()),
          );
          if (created == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('募集を作成'),
      ),
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: ScreenHeroBanner(
              asset: ScreenAssets.homeHero,
              height: 168,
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
                        const SizedBox(height: 2),
                        Text(
                          '募集一覧',
                          style: text.titleMedium?.copyWith(
                            color: AppColors.magentaDeep,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'プロフィール',
                    onPressed: () async {
                      await Navigator.of(context).push(
                        fadeRoute(const ProfileScreen()),
                      );
                      _reload();
                    },
                    icon: const Icon(Icons.person_outline),
                  ),
                  IconButton(
                    tooltip: '更新',
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('すべて'),
                    selected: _filterGame == null,
                    onSelected: (_) {
                      setState(() {
                        _filterGame = null;
                        _future = _load();
                      });
                    },
                  ),
                ),
                ...kGames.map(
                  (g) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(g),
                      selected: _filterGame == g,
                      onSelected: (_) {
                        setState(() {
                          _filterGame = g;
                          _future = _load();
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Listing>>(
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
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return EmptyStateArt(
                    asset: ScreenAssets.listingsEmpty,
                    mascotAsset: ScreenAssets.mascot,
                    title: 'まだ募集がありません',
                    message: '最初の募集を作成して、仲間を集めましょう。',
                    actionLabel: '募集を作成',
                    onAction: () async {
                      final created = await Navigator.of(context).push<bool>(
                        bounceFadeRoute(const CreateListingScreen()),
                      );
                      if (created == true) _reload();
                    },
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final l = items[i];
                    return StaggeredAppear(
                      index: i,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: GameTileThumb(
                          asset: ScreenAssets.tileForGame(l.game),
                        ),
                        title: Text(
                          l.game,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${l.hostDisplayName}${l.hostIsPremium ? ' ★' : ''} · ${l.memberCount}/${l.slots}人'
                          '${l.rankNote.isEmpty ? '' : ' · ${l.rankNote}'}'
                          '${l.voiceOptional ? ' · マイク任意' : ' · マイク希望'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListingStatusChip(status: l.status),
                            if (l.hostIsPremium) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.workspace_premium,
                                size: 20,
                                color: AppColors.magenta,
                              ),
                            ],
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () async {
                          await Navigator.of(context).push(
                            slideForwardRoute(
                              ListingDetailScreen(listingId: l.id),
                            ),
                          );
                          _reload();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

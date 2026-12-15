import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/models.dart';
import '../platform/store_billing.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  late Set<String> _favorites;
  bool _busy = false;
  bool _billingBusy = false;
  bool _deleteBusy = false;
  BillingStatus? _billing;
  String? _billingError;
  RatingSummary? _ratingSummary;
  String? _ratingError;
  List<BlockedUser> _blocks = const [];
  String? _blocksError;

  @override
  void initState() {
    super.initState();
    final user = context.read<SessionController>().user!;
    _name = TextEditingController(text: user.displayName);
    _favorites = {...user.favoriteGames};
    _loadBilling();
    _loadRatings();
    _loadBlocks();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadBilling() async {
    try {
      final status =
          await context.read<SessionController>().api.billingStatus();
      if (mounted) {
        setState(() {
          _billing = status;
          _billingError = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _billingError = e.message);
    } catch (e) {
      if (mounted) setState(() => _billingError = e.toString());
    }
  }

  Future<void> _loadRatings() async {
    try {
      final summary =
          await context.read<SessionController>().api.myRatingSummary();
      if (mounted) {
        setState(() {
          _ratingSummary = summary;
          _ratingError = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _ratingError = e.message);
    } catch (e) {
      if (mounted) setState(() => _ratingError = e.toString());
    }
  }

  Future<void> _loadBlocks() async {
    try {
      final blocks = await context.read<SessionController>().api.listBlocks();
      if (mounted) {
        setState(() {
          _blocks = blocks;
          _blocksError = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _blocksError = e.message);
    } catch (e) {
      if (mounted) setState(() => _blocksError = e.toString());
    }
  }

  Future<void> _openExternal(String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('リンクを開けませんでした')),
      );
    }
  }

  String _formatLedgerTime(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final local = parsed.toLocal();
    return DateFormat('yyyy/MM/dd HH:mm').format(local);
  }

  Future<void> _unblock(BlockedUser user) async {
    try {
      await context.read<SessionController>().api.unblockUser(user.userId);
      await _loadBlocks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.displayName} のブロックを解除しました')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('アカウントを削除しますか？'),
        content: const Text(
          '表示名・メールなどの個人情報は匿名化され、ログインできなくなります。'
          'この操作は取り消せません。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('削除する'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleteBusy = true);
    try {
      await context.read<SessionController>().deleteAccount();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('アカウントを削除しました')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _deleteBusy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await context.read<SessionController>().updateProfile(
            displayName: _name.text.trim(),
            favoriteGames: _favorites.toList(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存しました')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存に失敗しました: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startCheckout(String product) async {
    setState(() {
      _billingBusy = true;
      _billingError = null;
    });
    try {
      final session = await context
          .read<SessionController>()
          .api
          .createCheckout(product: product);
      final ok = await launchUrl(
        Uri.parse(session.url),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() => _billingError = 'ブラウザを開けませんでした');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('決済後、プロフィールを再読み込みしてください')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _billingError = e.message);
    } finally {
      if (mounted) setState(() => _billingBusy = false);
    }
  }

  Future<void> _mockPurchase(String product) async {
    setState(() {
      _billingBusy = true;
      _billingError = null;
    });
    final session = context.read<SessionController>();
    try {
      final result = await session.api.mockPurchase(product: product);
      await session.applyUser(result.user);
      if (!mounted) return;
      setState(() => _billing = result.status);
      final label = product.startsWith('points_') ? 'ポイント' : 'プレミアム';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$labelを付与しました（開発用）')),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _billingError = e.message);
    } finally {
      if (mounted) setState(() => _billingBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionController>().user!;
    final billing = _billing;
    final isPremium = billing?.isPremium ?? user.isPremium;
    final premiumUntil = billing?.premiumUntil ?? user.premiumUntil;
    final points = billing?.pointsBalance ?? user.pointsBalance;
    final packs = billing?.packs ?? const <PointPack>[];
    final rules = billing?.rulesJa ?? const <String>[];

    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('プロフィール'),
        actions: [
          IconButton(
            tooltip: '更新',
            onPressed: _billingBusy
                ? null
                : () async {
                    await context.read<SessionController>().refreshUser();
                    await _loadBilling();
                    await _loadRatings();
                    await _loadBlocks();
                  },
            icon: const Icon(Icons.refresh),
          ),
          TextButton(
            onPressed: () async {
              await context.read<SessionController>().logout();
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('ログアウト'),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ScreenHeroBanner(
            asset: ScreenAssets.profileHeader,
            height: 160,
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
                        style: text.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.displayName,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                MascotBadge(asset: ScreenAssets.mascot, size: 68),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Row(
              children: [
                Expanded(child: Text('メール: ${user.email}')),
                if (isPremium)
                  Chip(
                    avatar: Icon(
                      Icons.workspace_premium,
                      size: 18,
                      color: scheme.secondary,
                    ),
                    label: const Text('Premium'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: '表示名'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('好きなタイトル', style: text.titleSmall),
                Wrap(
                  spacing: 8,
                  children: kGames
                      .map(
                        (g) => FilterChip(
                          label: Text(g),
                          selected: _favorites.contains(g),
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _favorites.add(g);
                              } else {
                                _favorites.remove(g);
                              }
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? '保存中…' : '保存'),
                ),
                const SizedBox(height: 32),
                Text('受け取った評価', style: text.titleMedium),
                const SizedBox(height: 8),
                if (_ratingError != null)
                  Text(
                    _ratingError!,
                    style: TextStyle(color: scheme.error),
                  )
                else if (_ratingSummary == null)
                  const Text('読み込み中…')
                else if (_ratingSummary!.count == 0)
                  Text(
                    'まだ評価はありません',
                    style: text.bodyMedium,
                  )
                else
                  Text(
                    '平均 ${_ratingSummary!.averageScore?.toStringAsFixed(1) ?? '-'} / 5'
                    '（${_ratingSummary!.count}件）',
                  ),
                const SizedBox(height: 32),
                Text('ポイント', style: text.titleMedium),
                const SizedBox(height: 8),
                Text(
                  '残高: $points pt',
                  style: text.headlineSmall,
                ),
                if (billing?.freeCallsRemainingToday != null)
                  Text(
                    '本日の無料通話 残り ${billing!.freeCallsRemainingToday} 回',
                    style: text.bodySmall,
                  ),
                const SizedBox(height: 8),
                Text(
                  'ポイントが主課金です。プレミアム（30日）は共存し、同時募集の無料枠を広げます。',
                  style: text.bodySmall,
                ),
                if (rules.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...rules.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('・$r', style: text.bodySmall),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    '・募集: 無料同時 ${(billing?.freeMaxOpenListings ?? 1)} 件、追加 ${(billing?.extraListingCost ?? 50)} pt\n'
                    '・通話: 1日 ${(billing?.freeCallsPerDay ?? 1)} 回無料、超過 ${(billing?.callCost ?? 20)} pt',
                    style: text.bodySmall,
                  ),
                ],
                if (_billingError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _billingError!,
                    style: TextStyle(color: scheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                Text('ポイントを購入', style: text.titleSmall),
                const SizedBox(height: 8),
                if (isIosStoreBillingRestricted) ...[
                  Text(
                    'App Store 版ではポイント／プレミアム購入に In-App Purchase が必要です。'
                    '現在 IAP 未実装のため、iOS では外部決済（Stripe）を表示しません。',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 8),
                ],
                if (packs.isEmpty)
                  const Text('パック情報を読み込み中…')
                else
                  ...packs.map((pack) {
                    final showStripe = allowExternalStripeCheckout &&
                        billing?.stripeEnabled == true;
                    final showMock = allowMockPurchaseUi &&
                        billing?.mockPurchaseAvailable == true;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${pack.name} · ¥${pack.priceJpy}'),
                          ),
                          if (showStripe)
                            FilledButton.tonal(
                              onPressed: _billingBusy
                                  ? null
                                  : () => _startCheckout(pack.id),
                              child: Text(_billingBusy ? '…' : '購入'),
                            ),
                          if (showMock) ...[
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: _billingBusy
                                  ? null
                                  : () => _mockPurchase(pack.id),
                              child: const Text('開発用付与'),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                if (billing != null &&
                    !(allowExternalStripeCheckout && billing.stripeEnabled) &&
                    !(allowMockPurchaseUi && billing.mockPurchaseAvailable) &&
                    !isIosStoreBillingRestricted)
                  const Text('現在購入手段が利用できません。'),
                const SizedBox(height: 24),
                Text('ポイント履歴', style: text.titleSmall),
                const SizedBox(height: 8),
                if (billing == null)
                  const Text('読み込み中…')
                else if (billing.history.isEmpty)
                  Text(
                    'まだ履歴がありません',
                    style: text.bodySmall,
                  )
                else
                  ...billing.history.take(15).map((e) {
                    final sign = e.delta > 0 ? '+' : '';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(e.labelJa),
                      subtitle: Text(_formatLedgerTime(e.createdAt)),
                      trailing: Text('$sign${e.delta} → ${e.balanceAfter}'),
                    );
                  }),
                const SizedBox(height: 24),
                Text('プレミアム（任意）', style: text.titleMedium),
                const SizedBox(height: 8),
                Text(
                  isPremium
                      ? 'プレミアム有効（同時募集無料枠 ${billing?.premiumMaxOpenListings ?? 5} 件）'
                      : '未加入。同時募集無料枠を ${billing?.premiumMaxOpenListings ?? 5} 件に広げます（¥${billing?.premiumPriceJpy ?? 480} / ${billing?.premiumDurationDays ?? 30}日）。',
                ),
                if (isPremium && premiumUntil != null)
                  Text(
                    '有効期限: $premiumUntil',
                    style: text.bodySmall,
                  ),
                const SizedBox(height: 8),
                if (allowExternalStripeCheckout &&
                    billing?.stripeEnabled == true)
                  FilledButton.tonal(
                    onPressed: _billingBusy
                        ? null
                        : () => _startCheckout('premium_30d'),
                    child: Text(
                      _billingBusy
                          ? '準備中…'
                          : isPremium
                              ? 'プレミアムを延長'
                              : 'プレミアムを購入',
                    ),
                  ),
                if (allowMockPurchaseUi &&
                    billing?.mockPurchaseAvailable == true) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _billingBusy
                        ? null
                        : () => _mockPurchase('premium_30d'),
                    child: const Text('プレミアム（開発用）'),
                  ),
                ],
                const SizedBox(height: 32),
                Text('ブロックしたユーザー', style: text.titleMedium),
                const SizedBox(height: 8),
                if (_blocksError != null)
                  Text(
                    _blocksError!,
                    style: TextStyle(color: scheme.error),
                  )
                else if (_blocks.isEmpty)
                  Text('まだいません', style: text.bodySmall)
                else
                  ..._blocks.map(
                    (b) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(b.displayName),
                      trailing: TextButton(
                        onPressed: () => _unblock(b),
                        child: const Text('解除'),
                      ),
                    ),
                  ),
                const SizedBox(height: 32),
                Text('規約・サポート', style: text.titleMedium),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('利用規約'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openExternal(kTermsUrl),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('プライバシーポリシー'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openExternal(kPrivacyUrl),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('サポート・アカウント削除手順'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openExternal(kSupportUrl),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('運営連絡先'),
                  subtitle: Text(kSupportEmail),
                  trailing: const Icon(Icons.mail_outline, size: 18),
                  onTap: () => _openExternal(kSupportMailto),
                ),
                const SizedBox(height: 24),
                Text('アカウント', style: text.titleMedium),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _deleteBusy ? null : _confirmDeleteAccount,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(color: scheme.error),
                  ),
                  child: Text(_deleteBusy ? '削除中…' : 'アカウント削除'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Web からの削除依頼手順はサポートページにも記載しています。',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

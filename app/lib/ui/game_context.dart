import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/models.dart';
import 'screen_assets.dart';
import 'visuals.dart';

/// Japanese label for listing lifecycle status.
String listingStatusLabelJa(String status) {
  switch (status) {
    case 'in_game':
      return 'ゲーム中';
    case 'closed':
      return '終了';
    case 'open':
    default:
      return '募集中';
  }
}

Color listingStatusColor(String status) {
  switch (status) {
    case 'in_game':
      return AppColors.lemon;
    case 'closed':
      return const Color(0xFFBDBDBD);
    case 'open':
    default:
      return AppColors.mint;
  }
}

/// Compact sticker chip for listing / call headers.
class ListingStatusChip extends StatelessWidget {
  const ListingStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = listingStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: Text(
        listingStatusLabelJa(status),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
      ),
    );
  }
}

/// Game title + rank + status banner used inside the call room.
class CallGameContextBanner extends StatelessWidget {
  const CallGameContextBanner({
    super.key,
    required this.gameTitle,
    this.rankNote = '',
    this.status = 'open',
    this.roomName,
  });

  final String gameTitle;
  final String rankNote;
  final String status;
  final String? roomName;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline, width: 2.5),
      ),
      child: Row(
        children: [
          GameTileThumb(
            asset: ScreenAssets.tileForGame(gameTitle),
            size: 52,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gameTitle,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
                if (rankNote.isNotEmpty)
                  Text(
                    'ランク: $rankNote',
                    style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                if (roomName != null && roomName!.isNotEmpty)
                  Text(
                    'ルーム: $roomName',
                    style: text.labelSmall?.copyWith(
                      color: AppColors.cyanDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          ListingStatusChip(status: status),
        ],
      ),
    );
  }
}

/// Host-only status actions on listing detail (no new page).
class HostStatusActions extends StatelessWidget {
  const HostStatusActions({
    super.key,
    required this.listing,
    required this.onSetStatus,
    this.busy = false,
  });

  final Listing listing;
  final ValueChanged<String> onSetStatus;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final current = listing.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ホスト操作',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatusAction(
              label: '募集中',
              selected: current == 'open',
              onPressed: busy || current == 'open'
                  ? null
                  : () => onSetStatus('open'),
            ),
            _StatusAction(
              label: 'ゲーム中',
              selected: current == 'in_game',
              onPressed: busy || current == 'in_game'
                  ? null
                  : () => onSetStatus('in_game'),
            ),
            _StatusAction(
              label: '終了',
              selected: current == 'closed',
              onPressed: busy || current == 'closed'
                  ? null
                  : () => onSetStatus('closed'),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusAction extends StatelessWidget {
  const _StatusAction({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onPressed == null ? null : (_) => onPressed!(),
      selectedColor: AppColors.lemon,
      checkmarkColor: AppColors.ink,
      side: const BorderSide(color: AppColors.outline, width: 2),
    );
  }
}

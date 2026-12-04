import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Bottom control strip for an in-call room: mute / speaker / leave.
///
/// Mic stays optional — starting muted is the default product path.
class CallControlsBar extends StatelessWidget {
  const CallControlsBar({
    super.key,
    required this.micEnabled,
    required this.speakerOn,
    required this.onToggleMic,
    required this.onToggleSpeaker,
    required this.onLeave,
    this.micBusy = false,
    this.speakerBusy = false,
  });

  final bool micEnabled;
  final bool speakerOn;
  final bool micBusy;
  final bool speakerBusy;
  final VoidCallback? onToggleMic;
  final VoidCallback? onToggleSpeaker;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline, width: 2.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: _ControlChip(
                key: const Key('call_mute_btn'),
                icon: micEnabled ? Icons.mic : Icons.mic_off,
                label: micEnabled ? 'ミュート' : '解除',
                active: micEnabled,
                busy: micBusy,
                color: micEnabled ? AppColors.mint : AppColors.bubble,
                onPressed: micBusy ? null : onToggleMic,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ControlChip(
                key: const Key('call_speaker_btn'),
                icon: speakerOn ? Icons.volume_up : Icons.hearing,
                label: speakerOn ? 'スピーカー' : 'イヤホン',
                active: speakerOn,
                busy: speakerBusy,
                color: speakerOn ? AppColors.cyan : AppColors.surfaceAlt,
                onPressed: speakerBusy ? null : onToggleSpeaker,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ControlChip(
                key: const Key('call_leave_btn'),
                icon: Icons.call_end,
                label: '退出',
                active: true,
                color: const Color(0xFFFFCDD2),
                foreground: const Color(0xFFB71C1C),
                onPressed: onLeave,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlChip extends StatelessWidget {
  const _ControlChip({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.color,
    required this.onPressed,
    this.busy = false,
    this.foreground,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool busy;
  final Color color;
  final Color? foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? AppColors.ink;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: fg,
                  ),
                )
              else
                Icon(icon, color: fg, size: 26),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Confirm before leaving so accidental taps don't drop the call.
Future<bool> confirmLeaveCall(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: const Text('通話から退出しますか？'),
        content: const Text('退出しても募集には残ります。また入れます。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('退出する'),
          ),
        ],
      );
    },
  );
  return result == true;
}

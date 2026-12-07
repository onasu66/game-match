import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Soft candy wash behind heroes (not a flat single color).
BoxDecoration candyBackdrop({
  Alignment begin = Alignment.topLeft,
  Alignment end = Alignment.bottomRight,
}) {
  return BoxDecoration(
    gradient: LinearGradient(
      begin: begin,
      end: end,
      colors: [
        AppColors.bubble,
        AppColors.surfaceAlt,
        AppColors.mint.withValues(alpha: 0.45),
        AppColors.lemon.withValues(alpha: 0.35),
      ],
      stops: const [0.0, 0.35, 0.7, 1.0],
    ),
  );
}

/// Full-bleed hero image with a soft bottom fade into the scaffold.
class ScreenHeroBanner extends StatelessWidget {
  const ScreenHeroBanner({
    super.key,
    required this.asset,
    this.height = 168,
    this.child,
    this.alignment = Alignment.bottomLeft,
  });

  final String asset;
  final double height;
  final Widget? child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: candyBackdrop()),
          Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) =>
                ColoredBox(color: scheme.primaryContainer),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  scheme.surface.withValues(alpha: 0.1),
                  scheme.surface.withValues(alpha: 0.94),
                ],
                stops: const [0.3, 0.65, 1],
              ),
            ),
          ),
          if (child != null)
            Align(
              alignment: alignment,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: child,
              ),
            ),
        ],
      ),
    );
  }
}

/// Atmospheric full-screen background (call screen).
class AtmosphereBackground extends StatelessWidget {
  const AtmosphereBackground({
    super.key,
    required this.asset,
    required this.child,
  });

  final String asset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(decoration: candyBackdrop()),
        Image.asset(
          asset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              ColoredBox(color: scheme.surface),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scheme.surface.withValues(alpha: 0.45),
                scheme.surface.withValues(alpha: 0.82),
                scheme.surface.withValues(alpha: 0.96),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Empty / welcome mascot block with brand-forward copy.
class EmptyStateArt extends StatelessWidget {
  const EmptyStateArt({
    super.key,
    required this.asset,
    required this.title,
    required this.message,
    this.mascotAsset,
    this.compact = false,
    this.actionLabel,
    this.onAction,
  });

  final String asset;
  final String title;
  final String message;
  final String? mascotAsset;
  final bool compact;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final artMax = compact
            ? 220.0
            : (constraints.maxHeight.isFinite
                ? (constraints.maxHeight * 0.42).clamp(120.0, 280.0)
                : 220.0);
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 420,
                minHeight: constraints.hasBoundedHeight
                    ? constraints.maxHeight - 24
                    : 0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        constraints: BoxConstraints(maxHeight: artMax),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border:
                              Border.all(color: AppColors.outline, width: 3),
                          color: AppColors.white,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.bubble, AppColors.surfaceAlt],
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AspectRatio(
                          aspectRatio: compact ? 4 / 3 : 1,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Image.asset(
                              asset,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                      if (mascotAsset != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 6, bottom: 6),
                          child: MascotBadge(asset: mascotAsset!, size: 72),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style:
                        text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: text.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Inline error with a retry action (listings / detail load failures).
class ErrorRetryPanel extends StatelessWidget {
  const ErrorRetryPanel({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 40, color: scheme.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('再試行'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sticker-style mascot with thick outline (rounded square, not cropped circle).
class MascotBadge extends StatelessWidget {
  const MascotBadge({super.key, required this.asset, this.size = 96});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: AppColors.outline, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ColoredBox(
        color: AppColors.white,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => ColoredBox(
              color: AppColors.lemon,
              child: Icon(
                Icons.sports_esports,
                color: AppColors.ink,
                size: size * 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft staggered bounce for list children.
class StaggeredAppear extends StatelessWidget {
  const StaggeredAppear({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delayMs = (index * 40).clamp(0, 320);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delayMs),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        final t = value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: Transform.scale(
              scale: 0.96 + (0.04 * t),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Compact game tile with sticker outline.
class GameTileThumb extends StatelessWidget {
  const GameTileThumb({super.key, required this.asset, this.size = 48});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline, width: 2.5),
        color: AppColors.white,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => ColoredBox(
          color: AppColors.cyan,
          child: Icon(
            Icons.sports_esports,
            color: AppColors.ink,
            size: size * 0.45,
          ),
        ),
      ),
    );
  }
}

/// Brand wordmark — hero-level signal.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.style,
    this.align = TextAlign.center,
  });

  final TextStyle? style;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.headlineLarge;
    return Text(
      'Game Duo',
      textAlign: align,
      style: (style ?? base)?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
        color: AppColors.ink,
        shadows: const [
          Shadow(color: AppColors.cyan, offset: Offset(2, 2), blurRadius: 0),
          Shadow(color: AppColors.magenta, offset: Offset(-1, 1), blurRadius: 0),
        ],
      ),
    );
  }
}

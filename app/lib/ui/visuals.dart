import 'package:flutter/material.dart';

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
                  scheme.surface.withValues(alpha: 0.15),
                  scheme.surface.withValues(alpha: 0.92),
                ],
                stops: const [0.35, 0.7, 1],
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
                scheme.surface.withValues(alpha: 0.55),
                scheme.surface.withValues(alpha: 0.88),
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

/// Empty-state illustration with brand-forward copy.
class EmptyStateArt extends StatelessWidget {
  const EmptyStateArt({
    super.key,
    required this.asset,
    required this.title,
    required this.message,
  });

  final String asset;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: text.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft staggered fade/slide for list children.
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
    final delayMs = (index * 45).clamp(0, 360);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Compact game tile used as a list leading visual (not a card grid).
class GameTileThumb extends StatelessWidget {
  const GameTileThumb({super.key, required this.asset, this.size = 48});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => ColoredBox(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              Icons.sports_esports,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

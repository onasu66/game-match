import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../services/session.dart';
import '../ui/screen_assets.dart';
import '../ui/visuals.dart';

class AgeGateScreen extends StatelessWidget {
  const AgeGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: candyBackdrop()),
          Image.asset(
            ScreenAssets.authWelcome,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, error, stackTrace) =>
                ColoredBox(color: scheme.surface),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  scheme.surface.withValues(alpha: 0.15),
                  scheme.surface.withValues(alpha: 0.55),
                  scheme.surface.withValues(alpha: 0.96),
                ],
                stops: const [0.0, 0.42, 0.78],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 1),
                  Align(
                    alignment: Alignment.topCenter,
                    child: MascotBadge(asset: ScreenAssets.mascot, size: 148),
                  ),
                  const SizedBox(height: 18),
                  const BrandWordmark(),
                  const SizedBox(height: 10),
                  Text(
                    'ボイスでつながるマッチ体験',
                    style: text.titleMedium?.copyWith(
                      color: AppColors.magentaDeep,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'マッチ募集に参加するには、18歳以上である必要があります。',
                    style: text.bodyLarge?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.88),
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(flex: 2),
                  if (session.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        session.error!,
                        style: TextStyle(color: scheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  FilledButton(
                    onPressed: () => session.confirmAge(true),
                    child: const Text('18歳以上です'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => session.confirmAge(false),
                    child: const Text('18歳未満です'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

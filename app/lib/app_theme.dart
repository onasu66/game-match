import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Bundled Noto Sans JP family (see pubspec fonts).
const String kAppFontFamily = 'NotoSansJP';

/// Dopamine / candy pop palette (magenta · cyan · lemon · mint).
/// Avoids teal-minimal, purple-on-white AI defaults, and cream×terracotta.
class AppColors {
  AppColors._();

  static const magenta = Color(0xFFFF2D95);
  static const magentaDeep = Color(0xFFD6006E);
  static const cyan = Color(0xFF00D4FF);
  static const cyanDeep = Color(0xFF0090B8);
  static const lemon = Color(0xFFFFE566);
  static const mint = Color(0xFF7CFFCB);
  static const ink = Color(0xFF1A0A14);
  static const outline = Color(0xFF1A0A14);
  static const surface = Color(0xFFFFF7FC);
  static const surfaceAlt = Color(0xFFE8FBFF);
  static const bubble = Color(0xFFFFE0F0);
  static const white = Color(0xFFFFFFFF);
}

ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: AppColors.magenta,
    onPrimary: AppColors.white,
    secondary: AppColors.cyan,
    onSecondary: AppColors.ink,
    tertiary: AppColors.lemon,
    onTertiary: AppColors.ink,
    error: const Color(0xFFE53935),
    onError: AppColors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    primaryContainer: AppColors.bubble,
    onPrimaryContainer: AppColors.magentaDeep,
    secondaryContainer: AppColors.surfaceAlt,
    onSecondaryContainer: AppColors.cyanDeep,
    tertiaryContainer: AppColors.mint,
    onTertiaryContainer: AppColors.ink,
    outline: AppColors.outline,
    outlineVariant: AppColors.outline.withValues(alpha: 0.35),
  );

  // Do not set ThemeData.fontFamily — that overrides Material Icons and
  // turns icon glyphs into tofu (□). Apply the CJK face only on text themes.
  final base = ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.surface,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.outline, width: 2.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.outline, width: 2.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.magenta, width: 3),
      ),
    ),
  );

  final textTheme = base.textTheme.apply(
    fontFamily: kAppFontFamily,
    fontFamilyFallback: const [kAppFontFamily],
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  );
  final primaryTextTheme = base.primaryTextTheme.apply(
    fontFamily: kAppFontFamily,
    fontFamilyFallback: const [kAppFontFamily],
  );

  final stickerShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
    side: const BorderSide(color: AppColors.outline, width: 2.5),
  );

  return base.copyWith(
    textTheme: textTheme.copyWith(
      headlineLarge: textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
        height: 1.05,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      titleMedium: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
    ),
    primaryTextTheme: primaryTextTheme,
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: AppColors.surface.withValues(alpha: 0.94),
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      backgroundColor: AppColors.lemon,
      foregroundColor: AppColors.ink,
      elevation: 0,
      shape: stickerShape,
      extendedTextStyle: textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.magenta,
        foregroundColor: AppColors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: stickerShape,
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.white,
        side: const BorderSide(color: AppColors.outline, width: 2.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.magentaDeep,
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.white,
      selectedColor: AppColors.mint,
      secondarySelectedColor: AppColors.cyan,
      labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      secondaryLabelStyle:
          textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      side: const BorderSide(color: AppColors.outline, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      showCheckmark: false,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.outline.withValues(alpha: 0.12),
      space: 1,
      thickness: 2,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      behavior: SnackBarBehavior.floating,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
  );
}

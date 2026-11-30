import 'package:flutter/material.dart';

/// Bundled Noto Sans JP family (see pubspec fonts).
const String kAppFontFamily = 'NotoSansJP';

/// Brand teal / cyan + coral accents (aligned with screen-art assets).
class AppColors {
  AppColors._();

  static const tealDeep = Color(0xFF0B4F5C);
  static const teal = Color(0xFF176370);
  static const cyan = Color(0xFF2BB8C8);
  static const cyanSoft = Color(0xFFB8E8EF);
  static const coral = Color(0xFFE07A5F);
  static const coralSoft = Color(0xFFF3C9B8);
  static const surface = Color(0xFFF4FAFB);
  static const surfaceDim = Color(0xFFE4F0F2);
  static const ink = Color(0xFF123038);
}

ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    brightness: brightness,
    primary: AppColors.teal,
    onPrimary: Colors.white,
    secondary: AppColors.coral,
    onSecondary: Colors.white,
    tertiary: AppColors.cyan,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    primaryContainer: AppColors.cyanSoft,
    onPrimaryContainer: AppColors.tealDeep,
    secondaryContainer: AppColors.coralSoft,
    onSecondaryContainer: AppColors.tealDeep,
  );

  // Do not set ThemeData.fontFamily — that overrides Material Icons and
  // turns icon glyphs into tofu (□). Apply the CJK face only on text themes.
  final base = ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.surface,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.72),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.teal.withValues(alpha: 0.28)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cyan, width: 1.6),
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

  return base.copyWith(
    textTheme: textTheme.copyWith(
      headlineLarge: textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    primaryTextTheme: primaryTextTheme,
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: AppColors.surface.withValues(alpha: 0.92),
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
      ),
    ),
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      backgroundColor: AppColors.teal,
      foregroundColor: Colors.white,
      extendedTextStyle: textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.tealDeep,
        side: BorderSide(color: AppColors.teal.withValues(alpha: 0.45)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        textStyle: textTheme.labelLarge,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelStyle: textTheme.labelLarge,
      selectedColor: AppColors.cyanSoft,
      secondarySelectedColor: AppColors.coralSoft,
      side: BorderSide(color: AppColors.teal.withValues(alpha: 0.25)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.teal.withValues(alpha: 0.12),
      space: 1,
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

import 'package:flutter/material.dart';

import 'theme_controller.dart';

/// The four complete Vaulta visual systems. Colors are local constants so the
/// application remains visually complete when the device is offline.
class AppThemes {
  AppThemes._();

  static const canvas = Color(0xFF0A0E17);
  static const elevated = Color(0xFF141A29);
  static const electricBlue = Color(0xFF2F74FF);
  static const lightCanvas = Color(0xFFF5F5F7);
  static const lightInk = Color(0xFF121214);
  static const secondaryInk = Color(0xFF7A7A85);
  static const mintTag = Color(0xFFD9F9C7);
  static const mintInk = Color(0xFF19873C);
  static const coralTag = Color(0xFFFFE2E6);
  static const coralInk = Color(0xFFDF364E);
  static const skyTag = Color(0xFFE4EEFF);
  static const skyInk = Color(0xFF2563EB);
  static const butterTag = Color(0xFFFFF3D1);
  static const butterInk = Color(0xFFB45309);
  static const amberPending = Color(0xFFF59E0B);
  static const progressGradient = LinearGradient(
    colors: [Color(0xFF3B82F6), Color(0xFFA3E635)],
  );

  static ThemeData build(BankStyle style, BankAccent accent) {
    final dark = style != BankStyle.minimalistLight;
    final Color background;
    final Color surface;
    final Color foreground;
    final Color muted;
    final Color outline;
    final Color primary;

    switch (style) {
      case BankStyle.midnightGlass:
        background = canvas;
        surface = elevated;
        foreground = const Color(0xFFF5F7FC);
        muted = const Color(0xFFA0A9BA);
        outline = Colors.white.withValues(alpha: 0.08);
        primary = electricBlue;
      case BankStyle.minimalistLight:
        background = lightCanvas;
        surface = Colors.white;
        foreground = lightInk;
        muted = secondaryInk;
        outline = const Color(0xFFEBEBEF);
        primary = const Color(0xFF18181B);
      case BankStyle.amoledObsidian:
        background = Colors.black;
        surface = const Color(0xFF111318);
        foreground = const Color(0xFFF5F7FC);
        muted = const Color(0xFF9AA0AA);
        outline = Colors.white.withValues(alpha: 0.08);
        primary = accent.color;
      case BankStyle.customAccent:
        background = const Color(0xFF0A0E17);
        surface = const Color(0xFF141A29);
        foreground = const Color(0xFFF5F7FC);
        muted = const Color(0xFFA0A9BA);
        outline = Colors.white.withValues(alpha: 0.08);
        primary = accent.color;
    }

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: surface,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      secondary: accent.color,
      onSecondary: Colors.white,
      error: const Color(0xFFDF364E),
      surface: surface,
      onSurface: foreground,
      onSurfaceVariant: muted,
      outline: outline,
      outlineVariant: outline,
      surfaceTint: primary,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? Colors.transparent : background,
      canvasColor: background,
      dividerColor: outline,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      fontFamily: 'PlusJakartaSans',
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: foreground,
        displayColor: foreground,
        fontFamily: 'PlusJakartaSans',
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: foreground,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: style == BankStyle.minimalistLight ? 1 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: outline),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 50),
          shape: const StadiumBorder(),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surface,
        contentTextStyle: TextStyle(color: foreground),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        thumbColor: primary,
        inactiveTrackColor: outline,
      ),
    );
  }
}

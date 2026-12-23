import 'package:flutter/material.dart';

import 'appearance.dart';

/// Builds Material 3 [ThemeData] from the live [AppearanceState].
///
/// Dark is the default look from the reference design (deep charcoal cards,
/// chunky Poppins numerals). Light and AMOLED "just black" are first class.
class AppTheme {
  AppTheme._();

  /// Brand color used when dynamic color is off.
  static const brandSeed = Color(0xFF16A34A); // cricket pitch green

  static ColorScheme _scheme(AppearanceState a, Brightness brightness) {
    final seed = a.dynamicColor ? a.colorStyle.seed : brandSeed;
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);

    if (!isDark) {
      return base.copyWith(
        surface: a.colorStyleId == 'monochrome'
            ? const Color(0xFFFFFFFF)
            : base.surface,
      );
    }

    // Dark palette tuned to the Paisa reference: charcoal canvas + cards.
    final canvas = a.justBlack ? const Color(0xFF000000) : const Color(0xFF121214);
    final card = a.justBlack ? const Color(0xFF0F0F11) : const Color(0xFF232326);
    final cardHigh = a.justBlack ? const Color(0xFF17171A) : const Color(0xFF2E2E33);
    return base.copyWith(
      surface: card,
      surfaceContainer: card,
      surfaceContainerHigh: cardHigh,
      surfaceContainerHighest: cardHigh,
      surfaceContainerLow: a.justBlack ? const Color(0xFF0A0A0B) : const Color(0xFF1B1B1E),
      onSurface: const Color(0xFFF4F4F6),
      onSurfaceVariant: const Color(0xFFB6B6BD),
      outline: const Color(0xFF45454B),
      outlineVariant: const Color(0xFF2F2F35),
      surfaceBright: cardHigh,
      surfaceDim: canvas,
    );
  }

  /// Primary text colors for the current appearance (handy in widgets).
  static Brightness brightnessOf(AppearanceState a, BuildContext? context) {
    switch (a.themeMode) {
      case ThemeModePref.light:
        return Brightness.light;
      case ThemeModePref.dark:
        return Brightness.dark;
      case ThemeModePref.system:
        return PlatformDispatcherBrightness.current;
    }
  }

  static ThemeData of(AppearanceState a, Brightness brightness) {
    final scheme = _scheme(a, brightness);
    final isDark = brightness == Brightness.dark;
    final canvas = isDark
        ? (a.justBlack ? const Color(0xFF000000) : const Color(0xFF121214))
        : const Color(0xFFF4F4F6);
    final radius = BorderRadius.circular(a.cornerRadius);

    final text = ThemeData(brightness: brightness).textTheme.apply(
          fontFamily: 'Poppins',
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      fontFamily: 'Poppins',
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(a.cornerRadius + 8),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.onSurface,
        contentTextStyle: TextStyle(
          fontFamily: 'Poppins',
          color: scheme.surface,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHighest,
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: a.roundActionButton
            ? const CircleBorder()
            : RoundedRectangleBorder(borderRadius: radius),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.15),
        trackHeight: 6,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    );
  }
}

/// Small helper so widgets can resolve brightness without a BuildContext.
class PlatformDispatcherBrightness {
  static Brightness current = Brightness.dark;

  static void sync(MediaQueryData data) {
    current = data.platformBrightness;
  }
}

/// Resolves the app's effective [ThemeMode] from the appearance state.
ThemeMode themeModeOf(AppearanceState a) {
  switch (a.themeMode) {
    case ThemeModePref.light:
      return ThemeMode.light;
    case ThemeModePref.dark:
      return ThemeMode.dark;
    case ThemeModePref.system:
      return ThemeMode.system;
  }
}

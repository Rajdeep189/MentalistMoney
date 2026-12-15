import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The four live-switchable Vaulta themes.
enum VaultaThemeMode {
  midnightGlass,
  minimalistLight,
  amoledObsidian,
  customAccent,
}

extension VaultaThemeModeX on VaultaThemeMode {
  String get label => switch (this) {
        VaultaThemeMode.midnightGlass => 'Midnight Glass',
        VaultaThemeMode.minimalistLight => 'Minimalist Light',
        VaultaThemeMode.amoledObsidian => 'AMOLED Obsidian',
        VaultaThemeMode.customAccent => 'Custom Accent',
      };

  String get tagline => switch (this) {
        VaultaThemeMode.midnightGlass => 'Dark frosted glass with a radiant mesh glow',
        VaultaThemeMode.minimalistLight => 'Pure white, matte black CTA, pastel status tags',
        VaultaThemeMode.amoledObsidian => 'True black canvas with your accent',
        VaultaThemeMode.customAccent => 'Midnight canvas tuned to your accent',
      };
}

/// Accent presets for the Custom Accent Studio / AMOLED themes.
class AccentPreset {
  final String id;
  final String name;
  final Color primary;
  final Color soft;

  const AccentPreset({
    required this.id,
    required this.name,
    required this.primary,
    required this.soft,
  });
}

class AccentPresets {
  static const cobalt = AccentPreset(
    id: 'cobalt',
    name: 'Cobalt Blue',
    primary: Color(0xFF2F74FF),
    soft: Color(0xFF64A2FF),
  );
  static const emerald = AccentPreset(
    id: 'emerald',
    name: 'Emerald Mint',
    primary: Color(0xFF10B981),
    soft: Color(0xFFA3E635),
  );
  static const coral = AccentPreset(
    id: 'coral',
    name: 'Coral Rose',
    primary: Color(0xFFF43F5E),
    soft: Color(0xFFFB923C),
  );
  static const gold = AccentPreset(
    id: 'gold',
    name: 'Obsidian Gold',
    primary: Color(0xFFF59E0B),
    soft: Color(0xFFFCD34D),
  );
  static const violet = AccentPreset(
    id: 'violet',
    name: 'Deep Violet',
    primary: Color(0xFF8B5CF6),
    soft: Color(0xFFC4B5FD),
  );

  static const List<AccentPreset> all = [cobalt, emerald, coral, gold, violet];

  static AccentPreset byId(String id) =>
      all.firstWhere((a) => a.id == id, orElse: () => cobalt);
}

/// Fully-resolved design tokens for the active theme.
///
/// Screens read these via `ref.watch(vaultaThemeProvider)` so every pixel
/// (canvas, card, hairline, ink, accent, pastels) follows the live theme.
class VaultaTheme {
  final String name;
  final Brightness brightness;

  /// Canvas background.
  final Color canvas;

  /// Card surface.
  final Color card;

  /// Elevated surface (sheets, dialogs, chips).
  final Color cardElevated;

  /// Hairline border.
  final Color border;

  /// Primary ink.
  final Color ink;

  /// Secondary text.
  final Color inkMuted;

  /// Tertiary / faint text.
  final Color inkFaint;

  /// Primary accent.
  final Color accent;

  /// Accent gradient end (progress bars, mesh glow).
  final Color accentSoft;

  /// Text/icons on top of [accent].
  final Color onAccent;

  /// Primary CTA fill (matte black in light, accent in dark).
  final Color cta;

  /// Text/icons on top of [cta].
  final Color onCta;

  final Color success;
  final Color successBg;
  final Color danger;
  final Color dangerBg;
  final Color warning;
  final Color warningBg;
  final Color info;
  final Color infoBg;

  /// Whether the radiant mesh gradient shows behind content.
  final bool useMesh;

  /// Whether cards use frosted-glass (BackdropFilter) surfaces.
  final bool glass;

  /// Soft shadow color for light surfaces.
  final Color shadow;

  const VaultaTheme({
    required this.name,
    required this.brightness,
    required this.canvas,
    required this.card,
    required this.cardElevated,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.cta,
    required this.onCta,
    required this.success,
    required this.successBg,
    required this.danger,
    required this.dangerBg,
    required this.warning,
    required this.warningBg,
    required this.info,
    required this.infoBg,
    required this.useMesh,
    required this.glass,
    required this.shadow,
  });

  bool get isDark => brightness == Brightness.dark;

  /// Progress-bar gradient (fixed brand pair per the design system).
  Color get progressStart => const Color(0xFF3B82F6);
  Color get progressEnd => const Color(0xFFA3E635);

  /// Converts the design tokens into a Material [ThemeData].
  ThemeData toThemeData() {
    final base = isDark
        ? ThemeData.dark()
        : ThemeData.light();

    final scheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: accentSoft,
      onSecondary: onAccent,
      tertiary: info,
      onTertiary: infoBg,
      error: danger,
      onError: Colors.white,
      errorContainer: dangerBg,
      onErrorContainer: danger,
      surface: card,
      onSurface: ink,
      surfaceContainerHighest: cardElevated,
      onSurfaceVariant: inkMuted,
      outline: border,
      outlineVariant: border,
      inverseSurface: ink,
      onInverseSurface: canvas,
      inversePrimary: accent,
      shadow: shadow,
      scrim: Colors.black,
    );

    final text = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).copyWith(
      displayLarge: TextStyle(color: ink, fontWeight: FontWeight.w800),
      displayMedium: TextStyle(color: ink, fontWeight: FontWeight.w800),
      displaySmall: TextStyle(color: ink, fontWeight: FontWeight.w800),
      headlineLarge: TextStyle(color: ink, fontWeight: FontWeight.w800),
      headlineMedium: TextStyle(color: ink, fontWeight: FontWeight.w800),
      headlineSmall: TextStyle(color: ink, fontWeight: FontWeight.w700),
      titleLarge: TextStyle(color: ink, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(color: ink, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(color: ink, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(color: ink, fontWeight: FontWeight.w500),
      bodyMedium: TextStyle(color: inkMuted, fontWeight: FontWeight.w500),
      bodySmall: TextStyle(color: inkMuted, fontWeight: FontWeight.w500),
      labelLarge: TextStyle(color: ink, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(color: inkMuted, fontWeight: FontWeight.w600),
      labelSmall: TextStyle(color: inkFaint, fontWeight: FontWeight.w600),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardElevated,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: GoogleFonts.plusJakartaSans(color: canvas, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: TextStyle(color: inkFaint, fontWeight: FontWeight.w500),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cta,
          foregroundColor: onCta,
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? onAccent : inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : cardElevated,
        ),
      ),
      iconTheme: IconThemeData(color: ink),
    );
  }
}

/// Factory for the four themes.
class AppThemes {
  /// 1. Vaulta Midnight Glass (Dark Default)
  static VaultaTheme midnightGlass() => const VaultaTheme(
        name: 'Vaulta Midnight Glass',
        brightness: Brightness.dark,
        canvas: Color(0xFF0A0E17),
        card: Color(0xFF141A29),
        cardElevated: Color(0xFF1B2336),
        border: Color(0x14FFFFFF), // rgba(255,255,255,0.08)
        ink: Color(0xFFF4F7FF),
        inkMuted: Color(0xFF9AA7C7),
        inkFaint: Color(0xFF5E6B8C),
        accent: Color(0xFF2F74FF),
        accentSoft: Color(0xFF64A2FF),
        onAccent: Color(0xFFFFFFFF),
        cta: Color(0xFF2F74FF),
        onCta: Color(0xFFFFFFFF),
        success: Color(0xFF4ADE80),
        successBg: Color(0x1A4ADE80),
        danger: Color(0xFFFB7185),
        dangerBg: Color(0x1AFB7185),
        warning: Color(0xFFFBBF24),
        warningBg: Color(0x1AFBBF24),
        info: Color(0xFF64A2FF),
        infoBg: Color(0x1A64A2FF),
        useMesh: true,
        glass: true,
        shadow: Color(0xFF000000),
      );

  /// 2. Pure Minimalist Light
  static VaultaTheme minimalistLight() => const VaultaTheme(
        name: 'Pure Minimalist Light',
        brightness: Brightness.light,
        canvas: Color(0xFFF5F5F7),
        card: Color(0xFFFFFFFF),
        cardElevated: Color(0xFFFFFFFF),
        border: Color(0xFFEBEBEF),
        ink: Color(0xFF121214),
        inkMuted: Color(0xFF7A7A85),
        inkFaint: Color(0xFFB4B4BE),
        accent: Color(0xFF2563EB),
        accentSoft: Color(0xFF64A2FF),
        onAccent: Color(0xFFFFFFFF),
        cta: Color(0xFF18181B),
        onCta: Color(0xFFFFFFFF),
        success: Color(0xFF19873C),
        successBg: Color(0xFFD9F9C7),
        danger: Color(0xFFDF364E),
        dangerBg: Color(0xFFFFE2E6),
        warning: Color(0xFFF59E0B),
        warningBg: Color(0xFFFFF3D1),
        info: Color(0xFF2563EB),
        infoBg: Color(0xFFE4EEFF),
        useMesh: true,
        glass: false,
        shadow: Color(0x0A000000), // black 0.04
      );

  /// 3. AMOLED Obsidian (true black + user accent)
  static VaultaTheme amoledObsidian(AccentPreset accent) => VaultaTheme(
        name: 'AMOLED Obsidian',
        brightness: Brightness.dark,
        canvas: const Color(0xFF000000),
        card: const Color(0xFF111318),
        cardElevated: const Color(0xFF1A1D24),
        border: const Color(0x1FFFFFFF),
        ink: const Color(0xFFF5F5F7),
        inkMuted: const Color(0xFF8E8E9A),
        inkFaint: const Color(0xFF55555F),
        accent: accent.primary,
        accentSoft: accent.soft,
        onAccent: const Color(0xFFFFFFFF),
        cta: accent.primary,
        onCta: const Color(0xFFFFFFFF),
        success: const Color(0xFF4ADE80),
        successBg: const Color(0x1A4ADE80),
        danger: const Color(0xFFFB7185),
        dangerBg: const Color(0x1AFB7185),
        warning: const Color(0xFFFBBF24),
        warningBg: const Color(0x1AFBBF24),
        info: accent.soft,
        infoBg: const Color(0x1A64A2FF),
        useMesh: false,
        glass: false,
        shadow: const Color(0xFF000000),
      );

  /// 4. Custom Accent Studio (midnight canvas, user accent everywhere)
  static VaultaTheme customAccent(AccentPreset accent) => VaultaTheme(
        name: 'Custom Accent Studio',
        brightness: Brightness.dark,
        canvas: const Color(0xFF0A0E17),
        card: const Color(0xFF141A29),
        cardElevated: const Color(0xFF1B2336),
        border: const Color(0x14FFFFFF),
        ink: const Color(0xFFF4F7FF),
        inkMuted: const Color(0xFF9AA7C7),
        inkFaint: const Color(0xFF5E6B8C),
        accent: accent.primary,
        accentSoft: accent.soft,
        onAccent: const Color(0xFFFFFFFF),
        cta: accent.primary,
        onCta: const Color(0xFFFFFFFF),
        success: const Color(0xFF4ADE80),
        successBg: const Color(0x1A4ADE80),
        danger: const Color(0xFFFB7185),
        dangerBg: const Color(0x1AFB7185),
        warning: const Color(0xFFFBBF24),
        warningBg: const Color(0x1AFBBF24),
        info: accent.soft,
        infoBg: const Color(0x1A64A2FF),
        useMesh: true,
        glass: true,
        shadow: const Color(0xFF000000),
      );

  static VaultaTheme resolve(VaultaThemeMode mode, AccentPreset accent) {
    switch (mode) {
      case VaultaThemeMode.midnightGlass:
        return midnightGlass();
      case VaultaThemeMode.minimalistLight:
        return minimalistLight();
      case VaultaThemeMode.amoledObsidian:
        return amoledObsidian(accent);
      case VaultaThemeMode.customAccent:
        return customAccent(accent);
    }
  }
}

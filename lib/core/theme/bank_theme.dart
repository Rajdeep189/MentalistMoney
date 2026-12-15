import 'dart:ui';
import 'package:flutter/material.dart';
import 'theme_controller.dart';

/// Theme for the simulator, kept separate from the existing MoneyMan theme.
class BankTheme {
  static ThemeData build(BankAppearance appearance) {
    final style = appearance.style;
    final dark = style == BankStyle.amoledDark || style == BankStyle.obsidianGlass;
    final scheme = ColorScheme.fromSeed(seedColor: appearance.accent.color, brightness: dark ? Brightness.dark : Brightness.light);
    final background = switch (style) {
      BankStyle.minimalistLight => const Color(0xFFF6F7FB),
      BankStyle.amoledDark => Colors.black,
      BankStyle.obsidianGlass => const Color(0xFF0B1020),
      BankStyle.materialDynamic => scheme.surface,
    };
    final card = switch (style) {
      BankStyle.minimalistLight => Colors.white,
      BankStyle.amoledDark => const Color(0xFF12141A),
      BankStyle.obsidianGlass => const Color(0xFF1C2333),
      BankStyle.materialDynamic => scheme.surfaceContainerLow,
    };
    return ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(backgroundColor: background, foregroundColor: scheme.onSurface),
      cardTheme: CardThemeData(color: card, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: dark ? Colors.white12 : const Color(0xFFE7E9EF)))));
  }
}

/// Blur is clipped to the card bounds, rather than blurring the entire screen.
class BankSurface extends StatelessWidget {
  const BankSurface({super.key, required this.child, this.glass = false});
  final Widget child;
  final bool glass;
  @override
  Widget build(BuildContext context) {
    final contents = Padding(padding: const EdgeInsets.all(20), child: child);
    if (!glass) return Card(child: contents);
    return ClipRRect(borderRadius: BorderRadius.circular(18), child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withValues(alpha: 0.13))), child: contents),
    ));
  }
}

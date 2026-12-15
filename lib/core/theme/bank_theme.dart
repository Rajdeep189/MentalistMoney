import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_themes.dart';
import 'theme_controller.dart';

/// Compatibility facade used by the existing simulator screens.
class BankTheme {
  static ThemeData build(BankAppearance appearance) =>
      AppThemes.build(appearance.style, appearance.accent);
}

/// Locally blurred surface for cards and panels; no image or network access.
class BankSurface extends StatelessWidget {
  const BankSurface({super.key, required this.child, this.glass = false});

  final Widget child;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    final contents = Padding(padding: const EdgeInsets.all(20), child: child);
    if (!glass) return Card(child: contents);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.22),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: contents,
        ),
      ),
    );
  }
}

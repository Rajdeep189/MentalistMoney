import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_themes.dart';

/// The Vaulta frosted-glass surface.
///
/// In glass themes (Midnight / Custom Accent) it blurs the mesh behind it
/// with `BackdropFilter(sigma 18)` and layers a translucent white gradient
/// (`0.22 → 0.06`) with a crisp 1px white-alpha border. In flat themes it
/// renders a solid card with a soft shadow instead.
class GlassCard extends StatelessWidget {
  final Widget child;
  final VaultaTheme theme;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    required this.theme,
    this.padding = const EdgeInsets.all(18),
    this.radius = 22,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: theme.glass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.22),
                  Colors.white.withValues(alpha: 0.06),
                ],
              )
            : null,
        color: theme.glass ? null : theme.card,
        border: Border.all(color: theme.border),
        boxShadow: theme.glass
            ? null
            : [
                BoxShadow(
                  color: theme.shadow,
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: child,
    );

    if (theme.glass) {
      content = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: content,
        ),
      );
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: content,
        ),
      );
    }

    return content;
  }
}

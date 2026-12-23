import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/appearance.dart';

/// The universal surface of the app. Honors the live appearance:
/// card style (tonal / elevated / glass / outlined), corner radius,
/// optional blur (glass) and a soft entrance animation.
class AppCard extends ConsumerWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool animate;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(appearance.cornerRadius);

    BoxDecoration decoration;
    switch (appearance.cardStyle) {
      case CardStyle.tonal:
        decoration = BoxDecoration(
          color: color ?? scheme.surfaceContainer,
          borderRadius: radius,
        );
      case CardStyle.elevated:
        decoration = BoxDecoration(
          color: color ?? scheme.surfaceContainerHigh,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        );
      case CardStyle.glass:
        decoration = BoxDecoration(
          color: (color ?? scheme.surfaceContainerHigh)
              .withValues(alpha: 0.55),
          borderRadius: radius,
          border: Border.all(color: scheme.outlineVariant),
        );
      case CardStyle.outlined:
        decoration = BoxDecoration(
          color: color ?? Colors.transparent,
          borderRadius: radius,
          border: Border.all(color: scheme.outline, width: 1.4),
        );
    }

    Widget content = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (appearance.cardStyle == CardStyle.glass && appearance.blurEnabled) {
      content = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: appearance.blurSigma,
            sigmaY: appearance.blurSigma,
          ),
          child: content,
        ),
      );
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: content,
        ),
      );
    }

    if (animate && appearance.cardAnimations) {
      content = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - value)),
              child: child,
            ),
          );
        },
        child: content,
      );
    }

    return content;
  }
}

/// Small "(New)" material badge used on fresh features.
class NewBadge extends StatelessWidget {
  final String label;

  const NewBadge({super.key, this.label = 'New'});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: scheme.onPrimaryContainer,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

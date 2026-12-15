import 'package:flutter/material.dart';

import 'theme_controller.dart';

/// Lightweight local mesh glow used behind dark Vaulta screens. It paints a
/// few soft radial fields rather than loading a raster or a remote image.
class MeshBackground extends StatelessWidget {
  const MeshBackground({super.key, required this.child, required this.style});

  final Widget child;
  final BankStyle style;

  @override
  Widget build(BuildContext context) {
    final isMidnight = style == BankStyle.midnightGlass;
    final isDark = style != BankStyle.minimalistLight;
    if (!isDark) {
      return ColoredBox(color: const Color(0xFFF5F5F7), child: child);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: style == BankStyle.amoledObsidian
              ? Colors.black
              : const Color(0xFF0A0E17),
        ),
        if (isMidnight)
          const Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _VaultaMeshPainter())),
          ),
        child,
      ],
    );
  }
}

class _VaultaMeshPainter extends CustomPainter {
  const _VaultaMeshPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF11234B), Color(0xFF0A0E17), Color(0xFF0A0E17)],
        stops: [0, 0.52, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, base);

    void glow(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.6), color.withValues(alpha: 0.18), Colors.transparent],
          stops: const [0, 0.42, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    glow(Offset(size.width * 0.08, size.height * 0.02), size.width * 0.88,
        const Color(0xFF1D5BFF));
    glow(Offset(size.width * 0.98, size.height * 0.04), size.width * 0.78,
        const Color(0xFF64A2FF));
    glow(Offset(size.width * 0.53, -size.height * 0.18), size.width * 0.64,
        const Color(0xFFCFE2FF));

    final fade = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, const Color(0xFF0A0E17).withValues(alpha: 0.78), const Color(0xFF0A0E17)],
        stops: const [0.18, 0.68, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, fade);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

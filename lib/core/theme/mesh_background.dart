import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_themes.dart';

/// The Vaulta radiant mesh background.
///
/// A smooth multi-stop radial/linear glow — cobalt `#1D5BFF`, sky `#64A2FF`
/// and soft ice `#CFE2FF` — blended at the top of the canvas and fading
/// seamlessly into the theme canvas color behind the cards.
///
/// Painted once with [CustomPainter] (no per-frame cost) and cached by the
/// framework, so it stays at 60/120fps.
class MeshBackground extends StatelessWidget {
  final VaultaTheme theme;

  const MeshBackground({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(
        painter: _MeshPainter(theme),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  final VaultaTheme theme;

  _MeshPainter(this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    // Base canvas.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = theme.canvas,
    );

    if (!theme.useMesh) return;

    final isDark = theme.isDark;

    // Glow palette. In dark themes the cobalt/sky/ice trio from the spec;
    // in light themes the same hues at much lower alpha for a soft wash.
    final cobalt = isDark ? const Color(0xFF1D5BFF) : const Color(0xFFBFD6FF);
    final sky = isDark ? const Color(0xFF64A2FF) : const Color(0xFFD9E8FF);
    final ice = isDark ? const Color(0xFFCFE2FF) : const Color(0xFFEFF5FF);

    final accent = theme.accent;
    final accentSoft = theme.accentSoft;

    // 1) Cobalt bloom — top left.
    _radial(
      canvas,
      center: Offset(size.width * 0.12, size.height * 0.02),
      radius: size.width * 0.95,
      color: isDark ? cobalt : accent,
      peakAlpha: isDark ? 0.55 : 0.16,
    );

    // 2) Sky bloom — top right.
    _radial(
      canvas,
      center: Offset(size.width * 0.92, size.height * 0.06),
      radius: size.width * 0.85,
      color: isDark ? sky : accentSoft,
      peakAlpha: isDark ? 0.42 : 0.14,
    );

    // 3) Ice core — top center, brightest.
    _radial(
      canvas,
      center: Offset(size.width * 0.5, -size.height * 0.08),
      radius: size.width * 0.72,
      color: isDark ? ice : sky,
      peakAlpha: isDark ? 0.30 : 0.20,
    );

    // 4) Accent echo — lower right, very subtle, keeps dark themes alive
    //    when a custom accent is selected.
    if (isDark) {
      _radial(
        canvas,
        center: Offset(size.width * 1.05, size.height * 0.55),
        radius: size.width * 0.8,
        color: accent,
        peakAlpha: 0.10,
      );
    }

    // 5) Linear fade into the canvas so the glow never hard-stops.
    final fade = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        theme.canvas.withValues(alpha: 0),
        theme.canvas.withValues(alpha: isDark ? 0.55 : 0.35),
        theme.canvas,
      ],
      stops: const [0.0, 0.45, 0.8],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..shader = fade.createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  void _radial(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double peakAlpha,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = RadialGradient(
      center: Alignment.center,
      radius: 1.0,
      colors: [
        color.withValues(alpha: peakAlpha),
        color.withValues(alpha: peakAlpha * 0.45),
        color.withValues(alpha: 0),
      ],
      stops: const [0.0, 0.55, 1.0],
    );
    canvas.drawRect(
      rect,
      Paint()..shader = gradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _MeshPainter oldDelegate) {
    return oldDelegate.theme.canvas != theme.canvas ||
        oldDelegate.theme.accent != theme.accent ||
        oldDelegate.theme.accentSoft != theme.accentSoft ||
        oldDelegate.theme.isDark != theme.isDark ||
        oldDelegate.theme.useMesh != theme.useMesh;
  }
}

/// A soft top glow used behind hero sections (balances, card heroes).
class TopGlow extends StatelessWidget {
  final VaultaTheme theme;
  final double height;

  const TopGlow({super.key, required this.theme, this.height = 320});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: CustomPaint(painter: _TopGlowPainter(theme)),
    );
  }
}

class _TopGlowPainter extends CustomPainter {
  final VaultaTheme theme;

  _TopGlowPainter(this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    if (!theme.useMesh) return;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradient = RadialGradient(
      center: Alignment(0, -1.2),
      radius: 1.4,
      colors: [
        theme.accent.withValues(alpha: theme.isDark ? 0.35 : 0.14),
        theme.accentSoft.withValues(alpha: theme.isDark ? 0.18 : 0.08),
        theme.canvas.withValues(alpha: 0),
      ],
      stops: const [0.0, 0.5, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  @override
  bool shouldRepaint(covariant _TopGlowPainter oldDelegate) =>
      oldDelegate.theme.accent != theme.accent ||
      oldDelegate.theme.accentSoft != theme.accentSoft ||
      oldDelegate.theme.canvas != theme.canvas;
}

/// Small helper used by painters that need a normalized angle.
double degreesToRadians(double degrees) => degrees * math.pi / 180.0;

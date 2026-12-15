import 'package:flutter/material.dart';

/// The onboarding dot-matrix graphic (inspired by the reference design):
/// a grid of dots where a "0%" glyph is picked out in the accent color
/// and the rest stay faint. Painted once — zero per-frame cost.
class DotMatrix extends StatelessWidget {
  final Color accent;
  final Color faint;
  final double size;

  const DotMatrix({
    super.key,
    required this.accent,
    required this.faint,
    this.size = 220,
  });

  // 9 rows x 13 cols glyph: "0" on the left, "%" on the right.
  static const List<String> _glyph = [
    '....###.....#',
    '..##...##...#',
    '.##.....##..#',
    '.##.....##.#.',
    '##.......##..',
    '##.......##.#',
    '.##.....##..#',
    '.##.....##.#.',
    '..##...##...#',
    '....###.....#',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.72,
      child: CustomPaint(
        painter: _DotMatrixPainter(_glyph, accent, faint),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  final List<String> glyph;
  final Color accent;
  final Color faint;

  _DotMatrixPainter(this.glyph, this.accent, this.faint);

  @override
  void paint(Canvas canvas, Size size) {
    final rows = glyph.length;
    final cols = glyph.first.length;
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final radius = cellW * 0.32;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final center = Offset((c + 0.5) * cellW, (r + 0.5) * cellH);
        final isGlyph = glyph[r][c] == '#';
        canvas.drawCircle(
          center,
          radius,
          Paint()..color = isGlyph ? accent : faint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) {
    return oldDelegate.accent != accent || oldDelegate.faint != faint;
  }
}

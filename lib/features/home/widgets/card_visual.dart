import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../models/virtual_card.dart';

/// The Vaulta virtual card face: glass gradient, EMV chip, contactless
/// glyph, JetBrains Mono number and network wordmark.
///
/// Four style presets cycle through cobalt / emerald / coral / violet
/// gradient families. Frozen cards render desaturated with a badge.
class CardVisual extends StatelessWidget {
  final VirtualCard card;
  final double height;

  const CardVisual({super.key, required this.card, this.height = 190});

  static const List<List<Color>> stylePresets = [
    [Color(0xFF1D5BFF), Color(0xFF64A2FF), Color(0xFF0A1E4A)],
    [Color(0xFF059669), Color(0xFFA3E635), Color(0xFF052E1B)],
    [Color(0xFFF43F5E), Color(0xFFFB923C), Color(0xFF3B0A1E)],
    [Color(0xFF7C3AED), Color(0xFFC4B5FD), Color(0xFF1E0A3B)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = card.isFrozen
        ? const [Color(0xFF475569), Color(0xFF94A3B8), Color(0xFF1E293B)]
        : stylePresets[card.stylePreset % stylePresets.length];

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors[0].withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Frosted sheen.
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.04),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Soft light blob.
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Chip(),
                    const Spacer(),
                    const Icon(Icons.wifi_rounded, color: Colors.white, size: 22),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  card.groupedNumber,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 1.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CARD HOLDER',
                            style: TextStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: 1.2),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            card.holderName.toUpperCase(),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'EXPIRES',
                          style: TextStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          card.expiry,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    _NetworkMark(network: card.network),
                  ],
                ),
              ],
            ),
          ),
          if (card.isFrozen)
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.ac_unit_rounded, size: 13, color: Colors.white),
                    SizedBox(width: 5),
                    Text('FROZEN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 30,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
      ),
      child: CustomPaint(painter: _ChipLinesPainter()),
    );
  }
}

class _ChipLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    final midX = size.width / 2;
    final midY = size.height / 2;
    canvas.drawLine(Offset(midX, 0), Offset(midX, size.height), paint);
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), paint);
    canvas.drawLine(Offset(0, size.height * 0.25), Offset(midX, size.height * 0.25), paint);
    canvas.drawLine(Offset(midX, size.height * 0.75), Offset(size.width, size.height * 0.75), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NetworkMark extends StatelessWidget {
  final CardNetwork network;

  const _NetworkMark({required this.network});

  @override
  Widget build(BuildContext context) {
    switch (network) {
      case CardNetwork.visa:
        return const Text(
          'VISA',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: Colors.white,
            letterSpacing: 1,
          ),
        );
      case CardNetwork.mastercard:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 20, height: 20, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFEB001B))),
            Transform.translate(
              offset: const Offset(-8, 0),
              child: Container(width: 20, height: 20, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFF79E1B).withValues(alpha: 0.9))),
            ),
          ],
        );
      case CardNetwork.rupay:
        return const Text(
          'RuPay',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white),
        );
    }
  }
}

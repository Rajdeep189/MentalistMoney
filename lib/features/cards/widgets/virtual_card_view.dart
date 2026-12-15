import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../models/virtual_card.dart';

class VirtualCardView extends StatefulWidget {
  const VirtualCardView({super.key, required this.card, required this.bankName});
  final VirtualCard card;
  final String bankName;
  @override State<VirtualCardView> createState() => _VirtualCardViewState();
}
class _VirtualCardViewState extends State<VirtualCardView> with SingleTickerProviderStateMixin {
  late final AnimationController flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
  bool showNumber = false, showCvv = false;
  @override void dispose() { flip.dispose(); super.dispose(); }
  List<Color> get colors => switch (widget.card.finish) {
    'Brushed Titanium' => const [Color(0xFF8E9AA7), Color(0xFF35414C)],
    'Royal Gradient' => const [Color(0xFF5141D8), Color(0xFF183E91)],
    'Emerald Glass' => const [Color(0xFF008C72), Color(0xFF043D3C)],
    'Rose Gold' => const [Color(0xFFC78B7F), Color(0xFF70464E)],
    _ => const [Color(0xFF252A33), Color(0xFF080A0D)],
  };
  Color get metal => widget.card.finish == 'Rose Gold' ? const Color(0xFFFFD8C5) : widget.card.finish == 'Brushed Titanium' ? const Color(0xFFE1E7EB) : const Color(0xFFE4C278);
  @override Widget build(BuildContext context) {
    final card = widget.card;
    return AspectRatio(
      aspectRatio: 1.58,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          flip.isDismissed ? flip.forward() : flip.reverse();
        },
        child: AnimatedBuilder(
          animation: flip,
          builder: (context, _) {
            final progress = Curves.easeInOutCubic.transform(flip.value);
            final back = progress >= .5;
            final transform = Matrix4.identity()..setEntry(3, 2, .001)..rotateY(math.pi * progress);
            final side = Transform(
              alignment: Alignment.center,
              transform: back ? (Matrix4.identity()..rotateY(math.pi)) : Matrix4.identity(),
              child: back ? _back(card) : _front(card),
            );
            const grayscale = ColorFilter.matrix(<double>[
              .2126,.7152,.0722,0,0,
              .2126,.7152,.0722,0,0,
              .2126,.7152,.0722,0,0,
              0,0,0,1,0,
            ]);
            return Transform(
              alignment: Alignment.center,
              transform: transform,
              child: Stack(fit: StackFit.expand, children: [
                card.frozen ? ColorFiltered(colorFilter: grayscale, child: side) : side,
                if (card.frozen) Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: Container(
                        color: Colors.white.withValues(alpha: .28),
                        alignment: Alignment.center,
                        child: const Icon(Icons.ac_unit_rounded, color: Colors.white, size: 42),
                      ),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
  Widget _front(VirtualCard card) => _surface(card, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(widget.bankName.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, letterSpacing: 1.5, fontSize: 12))), Text(card.cardType.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.1))]),
    const Spacer(),
    Row(children: [_chip(), const SizedBox(width: 12), Transform.rotate(angle: math.pi / 2, child: Icon(Icons.wifi_rounded, color: Colors.white.withValues(alpha: .78), size: 27))]),
    const Spacer(),
    Row(children: [
      Expanded(child: InkWell(onTap: () => setState(() => showNumber = !showNumber), onLongPress: () => _copy(card.cardNumber), child: Text(showNumber ? _group(card.cardNumber) : '${card.cardNumber.length >= 4 ? card.cardNumber.substring(0, 4) : "4532"} •••• •••• ${card.lastFour}', style: const TextStyle(color: Colors.white, fontSize: 17, letterSpacing: 1.4, fontFamily: 'JetBrainsMono', fontFeatures: [FontFeature.tabularFigures()])))),
      IconButton(visualDensity: VisualDensity.compact, onPressed: () => _copy(card.cardNumber), icon: const Icon(Icons.copy_rounded, color: Colors.white70, size: 18), tooltip: 'Copy card number'),
    ]),
    const SizedBox(height: 4),
    Row(children: [Expanded(child: Text(card.cardholderName.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, letterSpacing: 1.3))), Text('VALID THRU  ${card.expiry}', style: const TextStyle(color: Colors.white70, fontSize: 10)), const SizedBox(width: 12), _network(card.network)]),
  ]));
  Widget _back(VirtualCard card) => _surface(card, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(height: 38, margin: const EdgeInsets.symmetric(horizontal: -20), color: Colors.black.withValues(alpha: .86)),
    const SizedBox(height: 18),
    Row(children: [Expanded(child: Container(height: 30, color: const Color(0xFFEEE6D6), alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 10), child: const Text('AUTHORIZED SIGNATURE', style: TextStyle(color: Colors.black45, fontSize: 9, fontStyle: FontStyle.italic)))), const SizedBox(width: 10), const Text('CVV', style: TextStyle(color: Colors.white70, fontSize: 9)), const SizedBox(width: 6), InkWell(onTap: () => setState(() => showCvv = !showCvv), child: Container(width: 45, height: 30, alignment: Alignment.center, color: Colors.white, child: Text(showCvv ? card.cvv : '•••', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, letterSpacing: 2))))]),
    const Spacer(),
    Row(children: [Expanded(child: Text('${widget.bankName} · ${card.cardType} DEMO', style: const TextStyle(color: Colors.white70, fontSize: 10))), _network(card.network)]),
    const SizedBox(height: 4),
    const Text('Offline simulator card · No payment network', style: TextStyle(color: Colors.white54, fontSize: 9)),
  ]));
  Widget _surface(VirtualCard card, Widget child) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: metal.withValues(alpha: .45)),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .20), blurRadius: 18, offset: const Offset(0, 10))],
    ),
    child: DefaultTextStyle(style: const TextStyle(color: Colors.white), child: child),
  );
  Widget _chip() => Container(width: 43, height: 32, decoration: BoxDecoration(color: metal, borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.black26)), child: Stack(children: [Center(child: Container(width: 24, height: 24, decoration: BoxDecoration(border: Border.all(color: Colors.black38), borderRadius: BorderRadius.circular(4)))), Positioned(left: 0, right: 0, top: 10, child: Container(height: 1, color: Colors.black38)), Positioned(left: 14, top: 0, bottom: 0, child: Container(width: 1, color: Colors.black38))]));
  Widget _network(String value) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(6)), child: Text(value.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 9, letterSpacing: .8)));
  String _group(String digits) => digits.replaceAllMapped(RegExp(r'.{1,4}'), (m) => '${m.group(0)} ').trim();
  Future<void> _copy(String value) async { await Clipboard.setData(ClipboardData(text: value.replaceAll(' ', ''))); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Card number copied'))); }
}

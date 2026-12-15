import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/database/local_prefs.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/amount_parser.dart';
import '../../providers/session_provider.dart';
import 'send_money_hub.dart';
import 'transfer_repository.dart';

class QrPayScreen extends ConsumerStatefulWidget { const QrPayScreen({super.key, this.initialTab = 0}); final int initialTab; @override ConsumerState<QrPayScreen> createState() => _QrPayScreenState(); }
class _QrPayScreenState extends ConsumerState<QrPayScreen> with SingleTickerProviderStateMixin {
  late int tab = widget.initialTab; final upi = TextEditingController(); final amount = TextEditingController(); late final AnimationController laser = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  @override void initState() { super.initState(); upi.text = ref.read(localPrefsProvider).getString('demo.upi') ?? 'demo@okaxis'; }
  @override void dispose() { upi.dispose(); amount.dispose(); laser.dispose(); super.dispose(); }
  String get payload { final value = parseMinor(amount.text); final rupees = value == null ? null : (value / 100).toStringAsFixed(2); return Uri(scheme: 'upi', host: 'pay', queryParameters: {'pa': upi.text.trim(), 'pn': ref.read(sessionProvider).name, 'cu': 'INR', if (value != null && value > 0) 'am': rupees!, 'tn': 'Offline demo payment'}).toString(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UPI / QR Pay')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('My QR')),
                ButtonSegment(value: 1, label: Text('Scan & Pay')),
              ],
              selected: {tab},
              onSelectionChanged: (value) => setState(() => tab = value.first),
            ),
            const SizedBox(height: 24),
            if (tab == 0) _myQr() else _scanner(),
          ],
        ),
      ),
    );
  }
  Widget _myQr() => Column(children: [Text('Receive with your demo UPI ID', style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 16), TextField(controller: upi, onChanged: (v) { setState(() {}); ref.read(localPrefsProvider).setString('demo.upi', v.trim()); }, decoration: const InputDecoration(labelText: 'Custom demo UPI ID', border: OutlineInputBorder())), const SizedBox(height: 12), TextField(controller: amount, onChanged: (_) => setState(() {}), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Set amount (optional)', border: OutlineInputBorder())), const SizedBox(height: 20), Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: QrImageView(data: payload, version: QrVersions.auto, size: 240, backgroundColor: Colors.white)), const SizedBox(height: 12), Text(upi.text, style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 16), FilledButton.icon(onPressed: RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z][A-Za-z0-9.-]{1,}$').hasMatch(upi.text.trim()) ? _shareQr : null, icon: const Icon(Icons.share_outlined), label: const Text('Share QR image')), const Text('Scannable UPI-format payload · Simulator only')]);
  Future<void> _shareQr() async {
    try { final painter = QrPainter(data: payload, version: QrVersions.auto, gapless: true); final ByteData? data = await painter.toImageData(900, format: ui.ImageByteFormat.png); if (data == null) throw StateError('QR image unavailable'); final dir = await getTemporaryDirectory(); final file = File('${dir.path}/aura-demo-qr.png'); await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes)); await Share.shareXFiles([XFile(file.path)], text: 'My demo UPI QR · ${upi.text}'); } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not share QR image.'))); }
  }
  Widget _scanner() => Column(
    children: [
      Text('Simulated QR scanner', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      const Text('No camera or payment gateway is needed. Pick a contact or enter a demo UPI ID.'),
      const SizedBox(height: 24),
      Container(
        height: 280,
        width: 280,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(24)),
        child: Stack(
          children: [
            Center(
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white70, width: 2),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: laser,
              builder: (_, __) => Positioned(
                left: 38,
                right: 38,
                top: 35 + laser.value * 205,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent,
                    boxShadow: [BoxShadow(color: Colors.cyanAccent.withValues(alpha: .8), blurRadius: 12)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: _manual, icon: const Icon(Icons.alternate_email), label: const Text('Enter demo UPI ID')),
      OutlinedButton.icon(onPressed: _contactPicker, icon: const Icon(Icons.contacts_outlined), label: const Text('Pick saved contact')),
    ],
  );
  Future<void> _manual() async { final c = TextEditingController(); try { final value = await showDialog<String>(context: context, builder: (d) => AlertDialog(title: const Text('Demo UPI ID'), content: TextField(controller: c, decoration: const InputDecoration(hintText: 'name@okaxis')), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Continue'))])); if (value != null && RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z][A-Za-z0-9.-]{1,}$').hasMatch(value) && mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => SendMoneyHub(initialUpi: value, initialName: value.split('@').first))); } finally { c.dispose(); } }
  Future<void> _contactPicker() async { final people = await loadBeneficiaries(ref); if (!mounted) return; if (people.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No saved contacts yet. Add one in Manage Contacts.'))); return; } final selected = await showModalBottomSheet<DemoBeneficiary>(context: context, builder: (context) => SafeArea(child: ListView(shrinkWrap: true, children: people.map((p) => ListTile(title: Text(p.name), subtitle: Text(p.isUpi ? p.upiId : p.accountNumber), onTap: () => Navigator.pop(context, p))).toList()))); if (selected != null && mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => SendMoneyHub(initialUpi: selected.isUpi ? selected.upiId : null, initialName: selected.name, initialAccountNumber: selected.isUpi ? null : selected.accountNumber, initialIfsc: selected.isUpi ? null : selected.routingCode, initialMode: selected.isUpi ? 0 : 1))); }
}

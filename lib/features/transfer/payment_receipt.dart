import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/bank_account.dart';

class PaymentReceipt extends ConsumerStatefulWidget {
  const PaymentReceipt({super.key, required this.amount, required this.currencyCode, required this.recipient, required this.source, required this.reference, required this.timestamp, this.isCredit = false});
  final int amount;
  final String currencyCode, recipient, reference;
  final BankAccount source;
  final DateTime timestamp;
  final bool isCredit;
  @override ConsumerState<PaymentReceipt> createState() => _PaymentReceiptState();
}

class _PaymentReceiptState extends ConsumerState<PaymentReceipt> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
  @override void dispose() { controller.dispose(); super.dispose(); }

  Future<void> shareReceipt() async {
    final document = pw.Document();
    final currency = AppCurrency.values.where((e) => e.code == widget.currencyCode).firstOrNull ?? ref.read(themeControllerProvider).currency;
    document.addPage(pw.Page(
      build: (_) => pw.Center(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(28),
          decoration: pw.BoxDecoration(border: pw.Border.all()),
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('AURA · DEMO RECEIPT', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 24),
              pw.Text(widget.isCredit ? 'Money received' : 'Payment successful', style: const pw.TextStyle(fontSize: 16)),
              pw.SizedBox(height: 12),
              pw.Text(CurrencyFormatter(currency).formatMinor(widget.amount), style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold)),
              pw.Divider(),
              pw.Text('Recipient / Sender: ${widget.recipient}'),
              pw.Text('Paid / credited to: ${widget.source.name}'),
              pw.Text('UTR / Reference: ${widget.reference}'),
              pw.Text('Date: ${DateFormat('d MMM yyyy, h:mm a').format(widget.timestamp)}'),
              pw.SizedBox(height: 18),
              pw.Text('Offline simulator only · No real funds moved', style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
      ),
    ));
    await Printing.sharePdf(bytes: await document.save(), filename: 'demo-receipt-${widget.reference}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrency.values.where((e) => e.code == widget.currencyCode).firstOrNull ?? ref.watch(themeControllerProvider).currency;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment receipt'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: CurvedAnimation(parent: controller, curve: Curves.elasticOut),
                    child: Container(
                      width: 96, height: 96,
                      decoration: BoxDecoration(color: Colors.green.withValues(alpha: .12), shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Colors.green, size: 64),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(widget.isCredit ? 'Credit simulated' : 'Payment successful', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(CurrencyFormatter(currency).formatMinor(widget.amount), style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 24),
                  Card(child: Column(children: [
                    _row('To / From', widget.recipient),
                    _row(widget.isCredit ? 'Credited to' : 'Paid from', widget.source.name),
                    _row('UTR / Reference Number', widget.reference),
                    _row('Date & time', DateFormat('d MMM yyyy · h:mm a').format(widget.timestamp)),
                  ])),
                  const SizedBox(height: 12),
                  const Text('Offline simulator only · No real funds moved', textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton.icon(onPressed: shareReceipt, icon: const Icon(Icons.share_outlined), label: const Text('Share receipt PDF')),
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(children: [Expanded(child: Text(label)), Flexible(child: Text(value, textAlign: TextAlign.right, overflow: TextOverflow.ellipsis))]),
  );
}

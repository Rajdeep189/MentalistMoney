import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/amount_parser.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/reference_generator.dart';
import '../../models/bank_account.dart';
import '../../providers/bank_providers.dart';
import '../../providers/session_provider.dart';
import 'local_alerts.dart';
import 'payment_receipt.dart';
import 'transfer_repository.dart';

class ReceiveMoneyScreen extends ConsumerStatefulWidget { const ReceiveMoneyScreen({super.key}); @override ConsumerState<ReceiveMoneyScreen> createState() => _ReceiveMoneyScreenState(); }
class _ReceiveMoneyScreenState extends ConsumerState<ReceiveMoneyScreen> {
  final sender = TextEditingController(), source = TextEditingController(), amount = TextEditingController(), note = TextEditingController();
  String? accountId; String category = 'Salary'; int delay = 0; bool busy = false;
  static const categories = ['Salary', 'Refund', 'Cashback', 'Client Payment', 'Gift'];
  @override void dispose() { sender.dispose(); source.dispose(); amount.dispose(); note.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final accounts = ref.watch(bankAccountsProvider).valueOrNull ?? [];
    return Scaffold(appBar: AppBar(title: const Text('Simulate Receive')), body: SafeArea(child: ListView(physics: const BouncingScrollPhysics(), padding: const EdgeInsets.all(20), children: [const Text('Create an incoming-credit event for your offline sandbox.'), const SizedBox(height: 20),
      TextField(controller: sender, decoration: const InputDecoration(labelText: 'Sender name', border: OutlineInputBorder())), const SizedBox(height: 14), TextField(controller: source, decoration: const InputDecoration(labelText: 'Sender UPI / account', border: OutlineInputBorder())), const SizedBox(height: 14),
      TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', border: OutlineInputBorder())), const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()), items: categories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => category = v ?? category)), const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: accounts.any((a) => a.id == accountId) ? accountId : null, decoration: const InputDecoration(labelText: 'Credit to account', border: OutlineInputBorder()), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} · ${a.currency}'))).toList(), onChanged: (v) => setState(() => accountId = v)), const SizedBox(height: 14),
      TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)', border: OutlineInputBorder())), const SizedBox(height: 14), DropdownButtonFormField<int>(value: delay, decoration: const InputDecoration(labelText: 'Credit alert delay', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: 0, child: Text('Instant')), DropdownMenuItem(value: 5, child: Text('5 seconds')), DropdownMenuItem(value: 15, child: Text('15 seconds'))], onChanged: (v) => setState(() => delay = v ?? 0)), const SizedBox(height: 22),
      FilledButton.icon(onPressed: busy ? null : () => _confirm(accounts), icon: const Icon(Icons.south_west), label: Text(busy ? 'Processing…' : 'Simulate incoming credit')), const SizedBox(height: 20), const Text('This changes only the local demo database. No real transfer is received.', textAlign: TextAlign.center),
    ])));
  }
  Future<void> _confirm(List<BankAccount> accounts) async {
    final value = parseMinor(amount.text), account = accounts.where((a) => a.id == accountId).firstOrNull;
    if (value == null || value <= 0 || account == null || sender.text.trim().isEmpty) { _show('Enter sender name, a positive amount and target account.'); return; }
    final fmt = CurrencyFormatter(AppCurrency.values.where((c) => c.code == account.currency).firstOrNull ?? AppCurrency.inr);
    final confirmed = await showModalBottomSheet<bool>(context: context, builder: (sheet) => SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text('Confirm simulated credit', style: Theme.of(sheet).textTheme.titleLarge), const SizedBox(height: 16), Text('From: ${sender.text.trim()}'), Text('Account: ${account.name}'), Text('Amount: ${fmt.formatMinor(value)}'), Text('Category: $category'), const SizedBox(height: 16), FilledButton(onPressed: () => Navigator.pop(sheet, true), child: const Text('Verify with MPIN')), TextButton(onPressed: () => Navigator.pop(sheet, false), child: const Text('Cancel'))]))));
    if (confirmed != true || !mounted) return;
    final verified = await _verifyPin(); if (verified != true || !mounted) return;
    setState(() => busy = true); final reference = createDemoReference(); final now = DateTime.now();
    try {
      final description = 'Incoming $category from ${sender.text.trim()}${source.text.trim().isEmpty ? '' : ' · ${source.text.trim()}'}${note.text.trim().isEmpty ? '' : ' · ${note.text.trim()}'}';
      await executeDemoTransfer(ref, source: account, amountMinor: value, description: description, reference: reference, credit: true);
      try { final suffix = account.accountNumber.length >= 4 ? account.accountNumber.substring(account.accountNumber.length - 4) : account.accountNumber; await LocalAlerts.instance.credited(title: 'Money credited', body: '${fmt.formatMinor(value)} credited to A/c XX$suffix via IMPS (DEMO)', delaySeconds: delay); } catch (_) { if (mounted) _show('Credit saved. Android notification could not be scheduled on this device.'); }
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentReceipt(amount: value, currencyCode: account.currency, recipient: sender.text.trim(), source: account, reference: reference, timestamp: now, isCredit: true)));
    } catch (_) { if (mounted) _show('Credit simulation failed; no changes were saved.'); }
    if (mounted) setState(() => busy = false);
  }
  Future<bool?> _verifyPin() {
    var pin = '';
    var wrong = false;
    return showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (sheet) => StatefulBuilder(
        builder: (context, refresh) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Verify with MPIN', style: Theme.of(context).textTheme.titleLarge),
                Text(wrong ? 'Incorrect MPIN. Try again.' : 'Enter your 4-digit demo MPIN'),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) => Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(i < pin.length ? Icons.circle : Icons.circle_outlined, size: 18),
                  )),
                ),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  childAspectRatio: 1.6,
                  children: ['1','2','3','4','5','6','7','8','9','Cancel','0','⌫'].map((key) => TextButton(
                    onPressed: () {
                      if (key == 'Cancel') { Navigator.pop(sheet, false); return; }
                      if (key == '⌫') {
                        if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
                        refresh(() {});
                        return;
                      }
                      if (pin.length < 4) pin += key;
                      if (pin.length == 4) {
                        if (ref.read(sessionProvider.notifier).verify(pin)) {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(sheet, true);
                        } else {
                          pin = '';
                          wrong = true;
                          HapticFeedback.vibrate();
                          refresh(() {});
                        }
                      } else {
                        refresh(() {});
                      }
                    },
                    child: Text(key, style: const TextStyle(fontSize: 20)),
                  )).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  void _show(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/amount_parser.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/reference_generator.dart';
import '../../core/theme/theme_controller.dart';
import '../../models/bank_account.dart';
import '../../providers/bank_providers.dart';
import '../../providers/session_provider.dart';
import 'payment_receipt.dart';
import 'transfer_repository.dart';
import 'beneficiary_manager.dart';

class SendMoneyHub extends ConsumerStatefulWidget {
  const SendMoneyHub({super.key, this.initialUpi, this.initialName, this.initialAccountNumber, this.initialIfsc, this.initialMode = 0});
  final String? initialUpi, initialName, initialAccountNumber, initialIfsc;
  final int initialMode;
  @override ConsumerState<SendMoneyHub> createState() => _SendMoneyHubState();
}
class _SendMoneyHubState extends ConsumerState<SendMoneyHub> {
  late int mode = widget.initialMode;
  final recipient = TextEditingController(), recipientName = TextEditingController(), amount = TextEditingController(), note = TextEditingController(), accountNumber = TextEditingController(), ifsc = TextEditingController();
  String? sourceId, destinationId, selectedCategory = 'Shopping', transferMode = 'IMPS';
  bool saveContact = false, working = false;
  static const categories = ['Shopping', 'Food', 'Travel', 'Bills', 'Education', 'Other'];
  static final upiPattern = RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z][A-Za-z0-9.-]{1,}$');
  @override void initState() { super.initState(); recipient.text = widget.initialUpi ?? ''; recipientName.text = widget.initialName ?? ''; accountNumber.text = widget.initialAccountNumber ?? ''; ifsc.text = widget.initialIfsc ?? ''; }
  @override void dispose() { for (final c in [recipient, recipientName, amount, note, accountNumber, ifsc]) { c.dispose(); } super.dispose(); }
  @override Widget build(BuildContext context) {
    final accounts = ref.watch(bankAccountsProvider).valueOrNull ?? [];
    return Scaffold(appBar: AppBar(title: const Text('Send Money'), actions: [IconButton(tooltip: 'Manage contacts', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BeneficiaryManager())), icon: const Icon(Icons.contacts_outlined))]), body: SafeArea(child: ListView(physics: const BouncingScrollPhysics(), padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
      const Text('Choose transfer type'), const SizedBox(height: 10), SegmentedButton<int>(segments: const [ButtonSegment(value: 0, label: Text('UPI / Mobile')), ButtonSegment(value: 1, label: Text('Bank transfer')), ButtonSegment(value: 2, label: Text('Self transfer'))], selected: {mode}, onSelectionChanged: (v) => setState(() => mode = v.first)), const SizedBox(height: 24),
      if (mode != 2) _savedContacts(),
      if (mode == 0) ...[
        TextField(controller: recipient, decoration: const InputDecoration(labelText: 'UPI ID or mobile number', hintText: 'name@okaxis or 9876543210', prefixIcon: Icon(Icons.alternate_email), border: OutlineInputBorder())), const SizedBox(height: 14),
        TextField(controller: recipientName, decoration: const InputDecoration(labelText: 'Recipient name', border: OutlineInputBorder())),
      ],
      if (mode == 1) ...[
        TextField(controller: accountNumber, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Account number', border: OutlineInputBorder())), const SizedBox(height: 14),
        TextField(controller: ifsc, textCapitalization: TextCapitalization.characters, maxLength: 11, decoration: const InputDecoration(labelText: 'IFSC code', border: OutlineInputBorder())), const SizedBox(height: 14),
        TextField(controller: recipientName, decoration: const InputDecoration(labelText: 'Beneficiary name', border: OutlineInputBorder())), const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: transferMode, decoration: const InputDecoration(labelText: 'Transfer mode', border: OutlineInputBorder()), items: const ['IMPS', 'NEFT', 'RTGS'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => transferMode = v ?? 'IMPS')),
      ],
      if (mode == 2) ...[
        DropdownButtonFormField<String>(value: accounts.any((a) => a.id == sourceId) ? sourceId : null, decoration: const InputDecoration(labelText: 'From account', border: OutlineInputBorder()), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} · ${a.currency}'))).toList(), onChanged: (v) => setState(() => sourceId = v)), const SizedBox(height: 14),
        DropdownButtonFormField<String>(value: accounts.any((a) => a.id == destinationId) ? destinationId : null, decoration: const InputDecoration(labelText: 'To account', border: OutlineInputBorder()), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} · ${a.currency}'))).toList(), onChanged: (v) => setState(() => destinationId = v)),
      ],
      const SizedBox(height: 18), if (mode != 2) _accountPicker(accounts), const SizedBox(height: 14),
      TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', border: OutlineInputBorder())), const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: selectedCategory, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()), items: categories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => selectedCategory = v)), const SizedBox(height: 14),
      TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)', border: OutlineInputBorder())), if (mode != 2) CheckboxListTile(contentPadding: EdgeInsets.zero, value: saveContact, onChanged: (v) => setState(() => saveContact = v ?? false), title: const Text('Save as beneficiary')),
      const SizedBox(height: 14), FilledButton.icon(onPressed: working ? null : () => _review(accounts), icon: const Icon(Icons.lock_outline), label: Text(working ? 'Processing…' : 'Review & Continue')),
      const SizedBox(height: 26), const Text('Simulator only · No real payment rails or bank APIs are used.', textAlign: TextAlign.center),
    ])));
  }
  Widget _savedContacts() => FutureBuilder<List<DemoBeneficiary>>(future: loadBeneficiaries(ref), builder: (context, snapshot) { final people = snapshot.data ?? []; if (people.isEmpty) return Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BeneficiaryManager())), icon: const Icon(Icons.person_add_alt), label: const Text('Add a saved contact'))); return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Quick pay'), const SizedBox(height: 8), SizedBox(height: 96, child: ListView(scrollDirection: Axis.horizontal, children: [...people.map((p) => InkWell(onTap: () => setState(() { recipientName.text = p.name; if (p.isUpi) recipient.text = p.upiId; else { accountNumber.text = p.accountNumber; ifsc.text = p.routingCode; mode = 1; } }), child: SizedBox(width: 76, child: Column(children: [CircleAvatar(child: Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase())), const SizedBox(height: 4), Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall)])))), InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BeneficiaryManager())), child: const SizedBox(width: 70, child: Column(children: [CircleAvatar(child: Icon(Icons.add)), SizedBox(height: 4), Text('Manage')])))]))]); });
  Widget _accountPicker(List<BankAccount> accounts) => DropdownButtonFormField<String>(value: accounts.any((a) => a.id == sourceId) ? sourceId : null, decoration: InputDecoration(labelText: mode == 2 ? 'Pay from (same as From Account)' : 'Pay from account', border: const OutlineInputBorder()), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} · ${CurrencyFormatter(AppCurrency.values.where((c) => c.code == a.currency).firstOrNull ?? AppCurrency.inr).formatMinor(a.balanceMinor)}'))).toList(), onChanged: (v) => setState(() { sourceId = v; if (mode == 2) destinationId ??= accounts.where((a) => a.id != v).firstOrNull?.id; }));
  Future<void> _review(List<BankAccount> accounts) async {
    final value = parseMinor(amount.text); final from = accounts.where((a) => a.id == sourceId).firstOrNull; final to = accounts.where((a) => a.id == destinationId).firstOrNull;
    final recipientValue = mode == 0 ? recipient.text.trim() : mode == 1 ? accountNumber.text.trim() : to?.name ?? '';
    final validRecipient = mode == 2 ? to != null && from != null && from.id != to.id && from.currency == to.currency : mode == 0 ? recipientValue.isNotEmpty && recipientName.text.trim().isNotEmpty && (upiPattern.hasMatch(recipientValue) || RegExp(r'^\+?\d{10,13}$').hasMatch(recipientValue)) : RegExp(r'^\d{6,18}$').hasMatch(accountNumber.text.trim()) && RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch(ifsc.text.trim()) && recipientName.text.trim().isNotEmpty;
    if (from == null || value == null || value <= 0 || !validRecipient) { _message('Check account, recipient details and amount.'); return; }
    if (mode == 2 && from.currency != to!.currency) { _message('Self transfers require matching currencies.'); return; }
    if (!ref.read(sessionProvider).allowOverdraft && from.balanceMinor < value) { _message('Insufficient available balance. Overdraft is disabled in Sandbox settings.'); return; }
    final fmt = CurrencyFormatter(AppCurrency.values.where((c) => c.code == from.currency).firstOrNull ?? AppCurrency.inr);
    final confirmed = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (sheet) => SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text('Review transfer', style: Theme.of(sheet).textTheme.titleLarge), const SizedBox(height: 14), _line('Recipient', mode == 2 ? to!.name : recipientName.text), _line('Destination', recipientValue), _line('From account', from.name), _line('Available balance', fmt.formatMinor(from.balanceMinor)), _line('Amount', fmt.formatMinor(value)), _line('Mode / category', mode == 1 ? transferMode! : selectedCategory!), if (ref.read(sessionProvider).allowOverdraft) const Text('Overdraft is enabled in Sandbox settings.', style: TextStyle(color: Colors.orange)), const SizedBox(height: 16), FilledButton(onPressed: () => Navigator.pop(sheet, true), child: const Text('Verify with MPIN')), TextButton(onPressed: () => Navigator.pop(sheet, false), child: const Text('Cancel'))]))));
    if (confirmed != true || !mounted) return;
    final verified = await _pinSheet(); if (verified != true || !mounted) return;
    setState(() => working = true);
    final reference = createDemoReference(); final now = DateTime.now();
    try {
      final description = mode == 2 ? 'Self transfer to ${to!.name}' : '${mode == 1 ? transferMode : 'UPI'} to ${recipientName.text.trim()} · ${selectedCategory ?? ''}';
      await executeDemoTransfer(ref, source: from, destination: mode == 2 ? to : null, amountMinor: value, description: '$description${note.text.trim().isEmpty ? '' : ' · ${note.text.trim()}'}', reference: reference, credit: false);
      if (saveContact && mode != 2) await saveBeneficiary(ref, DemoBeneficiary(id: IdGenerator.create(), name: recipientName.text.trim(), accountNumber: mode == 0 ? recipient.text.trim() : accountNumber.text.trim(), bankName: mode == 0 ? 'UPI' : transferMode!, routingCode: mode == 0 ? 'UPI:${recipient.text.trim()}' : ifsc.text.trim().toUpperCase()));
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentReceipt(amount: value, currencyCode: from.currency, recipient: mode == 2 ? to!.name : recipientName.text.trim(), source: from, reference: reference, timestamp: now)));
    } catch (e) { if (mounted) _message(e.toString().contains('Insufficient') ? 'Insufficient funds. Nothing was transferred.' : 'Transfer failed. No changes were saved.'); }
    if (mounted) setState(() => working = false);
  }
  Future<bool?> _pinSheet() {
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
                const SizedBox(height: 8),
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
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Widget _line(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(k)), Flexible(child: Text(v, textAlign: TextAlign.right))]));
}

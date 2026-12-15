import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/amount_parser.dart';
import '../../core/utils/id_generator.dart';
import '../../models/bank_account.dart';
import '../../providers/bank_providers.dart';

Future<void> showBalanceEditor(BuildContext context, WidgetRef ref, BankAccount account) async {
  final amount = TextEditingController();
  var mode = 'set';
  try {
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (sheet) => StatefulBuilder(builder: (context, setState) => Padding(padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.viewInsetsOf(context).bottom + 24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Edit demo balance', style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 16),
      SegmentedButton<String>(segments: const [ButtonSegment(value: 'set', label: Text('Set')), ButtonSegment(value: 'add', label: Text('Add')), ButtonSegment(value: 'deduct', label: Text('Deduct'))], selected: {mode}, onSelectionChanged: (v) => setState(() => mode = v.first)), const SizedBox(height: 16),
      TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder())), const SizedBox(height: 16),
      FilledButton(onPressed: () async { final value = parseMinor(amount.text); if (value == null) { ScaffoldMessenger.of(sheet).showSnackBar(const SnackBar(content: Text('Enter a valid non-negative amount.'))); return; } try { await changeBalance(ref, account, value, mode); if (sheet.mounted) Navigator.pop(sheet); } catch (_) { if (sheet.mounted) ScaffoldMessenger.of(sheet).showSnackBar(const SnackBar(content: Text('Could not update balance. Check available funds.'))); } }, child: const Text('Save adjustment')),
    ]))));
  } finally { amount.dispose(); }
}

Future<void> showAddAccount(BuildContext context, WidgetRef ref) async {
  final name = TextEditingController(), balance = TextEditingController(text: '0'), number = TextEditingController(), ifsc = TextEditingController();
  var type = 'Savings';
  try {
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (sheet) => StatefulBuilder(builder: (context, setState) => Padding(padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.viewInsetsOf(context).bottom + 24), child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Add demo account', style: Theme.of(context).textTheme.titleLarge),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Account name')),
      DropdownButtonFormField<String>(value: type, items: ['Savings', 'Current', 'Salary', 'Wallet'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => type = v ?? type), decoration: const InputDecoration(labelText: 'Account type')),
      TextField(controller: balance, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Initial balance')),
      TextField(controller: number, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Last four digits (optional)')),
      TextField(controller: ifsc, maxLength: 11, decoration: const InputDecoration(labelText: 'IFSC (optional)')), const SizedBox(height: 16),
      FilledButton(onPressed: () async { final value = parseMinor(balance.text); if (name.text.trim().isEmpty || value == null || (number.text.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(number.text)) || (ifsc.text.isNotEmpty && !RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch(ifsc.text))) { ScaffoldMessenger.of(sheet).showSnackBar(const SnackBar(content: Text('Check name, amount, last four digits and IFSC.'))); return; }
        try { final id = IdGenerator.create(); await ref.read(bankAccountsProvider.notifier).save(BankAccount(id: id, name: name.text.trim(), type: type, accountNumber: '10000000${number.text.isEmpty ? id.codeUnits.take(4).map((e) => (e % 10).toString()).join() : number.text}', ifsc: ifsc.text.toUpperCase(), currency: ref.read(themeControllerProvider).currency.code, balanceMinor: value)); if (sheet.mounted) Navigator.pop(sheet); } catch (_) { if (sheet.mounted) ScaffoldMessenger.of(sheet).showSnackBar(const SnackBar(content: Text('Could not save account.'))); }
      }, child: const Text('Create account')),
    ])))));
  } finally { name.dispose(); balance.dispose(); number.dispose(); ifsc.dispose(); }
}

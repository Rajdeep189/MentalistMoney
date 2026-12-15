import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/amount_parser.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/id_generator.dart';
import '../../models/bank_transaction.dart';
import '../../providers/bank_providers.dart';
import '../dashboard/account_sheets.dart';

class ActionScreen extends ConsumerStatefulWidget {
  const ActionScreen({super.key, required this.title});
  final String title;
  @override ConsumerState<ActionScreen> createState() => _ActionScreenState();
}
class _ActionScreenState extends ConsumerState<ActionScreen> {
  final amount = TextEditingController(), description = TextEditingController();
  String? selected, destination;
  bool busy = false;
  @override void dispose() { amount.dispose(); description.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final accounts = ref.watch(bankAccountsProvider).valueOrNull ?? [];
    final transactions = ref.watch(bankTransactionsProvider);
    final appearance = ref.watch(themeControllerProvider);
    final title = widget.title;
    final payment = ['Send Money', 'Scan & Pay', 'Receive', 'Pay Bills', 'Self Transfer'].contains(title);
    return Scaffold(appBar: AppBar(title: Text(title)), body: SafeArea(child: ListView(physics: const BouncingScrollPhysics(), padding: const EdgeInsets.all(20), children: [
      if (title == 'Cards') ...[const Icon(Icons.credit_card, size: 48), const SizedBox(height: 12), const Text('Virtual cards', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 12), FutureBuilder(future: ref.read(bankDatabaseProvider).all('cards'), builder: (context, snapshot) => Text(snapshot.hasError ? 'Unable to load cards.' : snapshot.hasData ? (snapshot.data!.isEmpty ? 'No demo cards yet. Card creation is coming in a later step.' : '${snapshot.data!.length} demo cards') : 'Loading…'))],
      if (title == 'Services') ...[const Text('Explore demo services', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 16), for (final entry in ['FD / RD', 'Loans', 'Pay Bills', 'Statement']) Card(child: ListTile(title: Text(entry), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/action/${Uri.encodeComponent(entry)}')))],
      if (title == 'Sandbox Editor') ...[const Text('Edit a demo account balance directly. All changes are local.', style: TextStyle(fontSize: 16)), for (final account in accounts) ListTile(title: Text(account.name), subtitle: Text(account.type), trailing: const Icon(Icons.edit_outlined), onTap: () => showBalanceEditor(context, ref, account)), OutlinedButton.icon(onPressed: () => showAddAccount(context, ref), icon: const Icon(Icons.add), label: const Text('Add account'))],
      if (title == 'FD / RD' || title == 'Loans') ...[Text(title == 'Loans' ? 'Demo loans' : 'Demo deposits', style: Theme.of(context).textTheme.headlineSmall), const SizedBox(height: 12), FutureBuilder(future: ref.read(bankDatabaseProvider).all(title == 'Loans' ? 'loans' : 'deposits'), builder: (context, snapshot) => Text(snapshot.hasError ? 'Unable to load records.' : snapshot.hasData ? (snapshot.data!.isEmpty ? 'No records yet. Creating products is not available in this foundation.' : '${snapshot.data!.length} local records') : 'Loading…'))],
      if (title == 'Statement') ...[Text('Passbook & analytics', style: Theme.of(context).textTheme.headlineSmall), const SizedBox(height: 12), transactions.when(loading: () => const CircularProgressIndicator(), error: (e, s) => const Text('Unable to load passbook.'), data: (items) => items.isEmpty ? const Text('No transactions yet.') : Column(children: items.map((t) { final a = accounts.where((a) => a.id == t.accountId).firstOrNull; final c = AppCurrency.values.where((c) => c.code == a?.currency).firstOrNull ?? appearance.currency; final date = DateTime.tryParse(t.createdAt); return ListTile(contentPadding: EdgeInsets.zero, leading: Icon(t.type == 'credit' ? Icons.south_west : Icons.north_east), title: Text(t.description), subtitle: Text('${a?.name ?? 'Account'} · ${date == null ? t.createdAt : DateFormat('d MMM yyyy, h:mm a').format(date)}'), trailing: Text('${t.type == 'credit' ? '+' : '-'}${CurrencyFormatter(c).formatMinor(t.amountMinor)}')); }).toList()))],
      if (payment) ...[
        Text(title == 'Scan & Pay' ? 'Enter a simulated payment manually. QR scanning is not available yet.' : 'This is a local simulation. No real money moves.', style: Theme.of(context).textTheme.bodyLarge), const SizedBox(height: 20),
        if (accounts.isEmpty) const Text('Create an account first.') else ...[
          DropdownButtonFormField<String>(value: accounts.any((a) => a.id == selected) ? selected : null, decoration: const InputDecoration(labelText: 'Account', border: OutlineInputBorder()), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.currency})'))).toList(), onChanged: (v) => setState(() => selected = v)), const SizedBox(height: 16),
          if (title == 'Self Transfer') ...[DropdownButtonFormField<String>(value: accounts.any((a) => a.id == destination) ? destination : null, decoration: const InputDecoration(labelText: 'To account (same currency)', border: OutlineInputBorder()), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.currency})'))).toList(), onChanged: (v) => setState(() => destination = v)), const SizedBox(height: 16)],
          TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder())), const SizedBox(height: 16),
          TextField(controller: description, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder())), const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : () async {
            final value = parseMinor(amount.text); final source = accounts.where((a) => a.id == selected).firstOrNull; final dest = accounts.where((a) => a.id == destination).firstOrNull;
            if (value == null || value <= 0 || source == null || (title == 'Self Transfer' && (dest == null || dest.id == source.id || dest.currency != source.currency))) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check the amount and select valid accounts of the same currency.'))); return; }
            setState(() => busy = true);
            try {
              final note = description.text.trim().isEmpty ? title : description.text.trim();
              if (title == 'Self Transfer') {
                final target = dest!;
                final db = await ref.read(bankDatabaseProvider).database;
                await db.transaction((txn) async {
                  final from = await txn.query('accounts', where: 'id = ?', whereArgs: [source.id]); final to = await txn.query('accounts', where: 'id = ?', whereArgs: [target.id]);
                  if (from.isEmpty || to.isEmpty || (from.first['balance_minor'] as int) < value) throw StateError('Insufficient funds');
                  await txn.rawUpdate('UPDATE accounts SET balance_minor = balance_minor - ? WHERE id = ?', [value, source.id]);
                  await txn.rawUpdate('UPDATE accounts SET balance_minor = balance_minor + ? WHERE id = ?', [value, target.id]);
                  final date = DateTime.now().toIso8601String();
                  for (final entry in [(source.id, 'debit'), (target.id, 'credit')]) { await txn.insert('transactions', BankTransaction(id: IdGenerator.create(), accountId: entry.$1, description: note, amountMinor: value, type: entry.$2, createdAt: date).toMap()); }
                });
                await ref.read(bankAccountsProvider.notifier).reload(); await ref.read(bankTransactionsProvider.notifier).reload();
              } else { await changeBalance(ref, source, value, title == 'Receive' ? 'add' : 'deduct', description: note); }
              if (context.mounted) { amount.clear(); description.clear(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demo transaction saved.'))); }
            } catch (_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save. Check available balance.'))); }
            if (mounted) setState(() => busy = false);
          }, child: Text(busy ? 'Saving…' : 'Confirm simulation')),
        ],
      ],
      const SizedBox(height: 90),
    ])));
  }
}

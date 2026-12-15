import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/bank_account.dart';
import '../../providers/bank_providers.dart';
import '../../providers/session_provider.dart';
import 'account_sheets.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}
class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final page = PageController(viewportFraction: .88);
  double selected = 0;
  bool hidden = false;
  @override
  void initState() { super.initState(); page.addListener(() { if (mounted) setState(() => selected = page.page ?? 0); }); }
  @override
  void dispose() { page.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context); final appearance = ref.watch(themeControllerProvider); final session = ref.watch(sessionProvider);
    final accounts = ref.watch(bankAccountsProvider); final txs = ref.watch(bankTransactionsProvider);
    final actions = <(String, IconData)>[('Send Money', Icons.north_east), ('Scan & Pay', Icons.qr_code_scanner), ('Self Transfer', Icons.swap_horiz), ('Receive', Icons.south_west), ('Pay Bills', Icons.receipt_long_outlined), ('FD / RD', Icons.savings_outlined), ('Loans', Icons.account_balance_outlined), ('Statement', Icons.description_outlined)];
    return Scaffold(body: SafeArea(child: ListView(physics: const BouncingScrollPhysics(), children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 18, 12, 18), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('GOOD TO SEE YOU', style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.3)), const SizedBox(height: 4), Text(session.name, style: theme.textTheme.titleLarge, overflow: TextOverflow.ellipsis), const SizedBox(height: 4), Wrap(spacing: 6, children: [Chip(visualDensity: VisualDensity.compact, label: Text(appearance.bankName)), if (session.showDemo) const Chip(visualDensity: VisualDensity.compact, label: Text('DEMO'))])])), IconButton(tooltip: 'Sandbox editor', onPressed: () => context.push('/action/Sandbox Editor'), icon: const Icon(Icons.auto_fix_high_outlined)), IconButton(tooltip: 'Settings', onPressed: () => context.push('/settings'), icon: const Icon(Icons.settings_outlined))])),
      SizedBox(height: 220, child: accounts.when(loading: () => const Center(child: CircularProgressIndicator()), error: (e, s) => const Center(child: Text('Unable to load accounts')), data: (items) => PageView.builder(controller: page, physics: const BouncingScrollPhysics(), itemCount: items.length + 1, itemBuilder: (context, index) {
        final scale = (1 - ((selected - index).abs() * .06)).clamp(.92, 1.0);
        return Transform.scale(scale: scale, child: index == items.length ? Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => showAddAccount(context, ref), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_circle_outline, size: 36), SizedBox(height: 8), Text('Add Account')])))) : _accountCard(context, items[index]));
      }))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Quick actions', style: theme.textTheme.titleLarge), const SizedBox(height: 12),
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: actions.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: 86), itemBuilder: (context, i) => InkWell(onTap: () => context.push('/action/${Uri.encodeComponent(actions[i].$1)}'), child: Column(children: [CircleAvatar(backgroundColor: theme.colorScheme.primaryContainer, child: Icon(actions[i].$2, color: theme.colorScheme.onPrimaryContainer)), const SizedBox(height: 6), Text(actions[i].$1, maxLines: 2, textAlign: TextAlign.center, style: theme.textTheme.labelSmall)]))),
        const SizedBox(height: 18), Text('Monthly cashflow', style: theme.textTheme.titleLarge), const SizedBox(height: 10),
        Card(child: Padding(padding: const EdgeInsets.all(18), child: txs.when(loading: () => const LinearProgressIndicator(), error: (e, s) => const Text('Unable to load cashflow'), data: (items) {
          final now = DateTime.now(); final month = items.where((t) { final d = DateTime.tryParse(t.createdAt); return d != null && d.year == now.year && d.month == now.month; }).toList();
          // Only the selected currency can be summed without an exchange rate.
          final eligible = accounts.valueOrNull?.where((a) => a.currency == appearance.currency.code).map((a) => a.id).toSet() ?? <String>{};
          final credit = month.where((t) => eligible.contains(t.accountId) && t.type == 'credit').fold<int>(0, (n, t) => n + t.amountMinor);
          final debit = month.where((t) => eligible.contains(t.accountId) && t.type == 'debit').fold<int>(0, (n, t) => n + t.amountMinor);
          final fmt = CurrencyFormatter(appearance.currency);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: _flow('Inflow', fmt.formatMinor(credit), Colors.green)), Expanded(child: _flow('Outflow', fmt.formatMinor(debit), theme.colorScheme.error))]), const SizedBox(height: 6), Text('${appearance.currency.code} accounts only', style: theme.textTheme.labelSmall)]);
        }))),
        const SizedBox(height: 22), Row(children: [Expanded(child: Text('Recent transactions', style: theme.textTheme.titleLarge)), TextButton(onPressed: () => context.push('/action/Statement'), child: const Text('See All'))]),
        txs.when(loading: () => const Center(child: CircularProgressIndicator()), error: (e, s) => const Text('Unable to load transactions'), data: (items) => items.isEmpty ? const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('No transactions yet.')) : Column(children: items.take(6).map((t) { final account = accounts.valueOrNull?.where((a) => a.id == t.accountId).firstOrNull; final c = AppCurrency.values.where((c) => c.code == account?.currency).firstOrNull ?? appearance.currency; final credit = t.type == 'credit'; final date = DateTime.tryParse(t.createdAt); return ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Icon(credit ? Icons.south_west : Icons.north_east)), title: Text(t.description), subtitle: Text(date == null ? t.createdAt : DateFormat('d MMM · h:mm a').format(date)), trailing: Text('${credit ? '+' : '-'}${CurrencyFormatter(c).formatMinor(t.amountMinor)}', style: TextStyle(color: credit ? Colors.green : theme.colorScheme.error, fontWeight: FontWeight.w600))); }).toList())), const SizedBox(height: 100),
      ])),
    ])));
  }
  Widget _flow(String label, String amount, Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label), const SizedBox(height: 6), Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold))]);
  Widget _accountCard(BuildContext context, BankAccount account) {
    final currency = AppCurrency.values.where((e) => e.code == account.currency).firstOrNull ?? AppCurrency.inr;
    return _AccountCard(account: account, currency: currency, hidden: hidden, onToggle: () => setState(() => hidden = !hidden), onEdit: () => showBalanceEditor(context, ref, account));
  }
}
class _AccountCard extends StatefulWidget {
  const _AccountCard({required this.account, required this.currency, required this.hidden, required this.onToggle, required this.onEdit});
  final BankAccount account; final AppCurrency currency; final bool hidden; final VoidCallback onToggle, onEdit;
  @override State<_AccountCard> createState() => _AccountCardState();
}
class _AccountCardState extends State<_AccountCard> {
  bool revealed = false;
  @override Widget build(BuildContext context) {
    final a = widget.account; final color = Theme.of(context).colorScheme.primary;
    return Container(margin: const EdgeInsets.symmetric(horizontal: 5), padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: [color, Color.alphaBlend(Colors.black.withValues(alpha: .35), color)], begin: Alignment.topLeft, end: Alignment.bottomRight)), child: DefaultTextStyle(style: const TextStyle(color: Colors.white), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('${a.name} · ${a.type}', overflow: TextOverflow.ellipsis)), IconButton(onPressed: widget.onToggle, icon: Icon(widget.hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white), tooltip: 'Toggle balance')]),
      InkWell(onTap: () => setState(() => revealed = !revealed), child: Text(revealed ? '${a.accountNumber}  ${a.ifsc.isEmpty ? 'No IFSC' : a.ifsc}' : '•••• ${a.accountNumber.length > 4 ? a.accountNumber.substring(a.accountNumber.length - 4) : a.accountNumber}')),
      const Spacer(), GestureDetector(onLongPress: widget.onEdit, child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: widget.hidden ? Text('${widget.currency.symbol} ••••••', key: const ValueKey('hidden'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)) : TweenAnimationBuilder<double>(key: const ValueKey('balance'), tween: Tween(end: a.balanceMinor.toDouble()), duration: const Duration(milliseconds: 700), builder: (context, value, _) => Text(CurrencyFormatter(widget.currency).formatMinor(value.round()), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))))),
      Align(alignment: Alignment.centerRight, child: ActionChip(visualDensity: VisualDensity.compact, label: const Text('Edit balance'), onPressed: widget.onEdit)),
    ])));
  }
}

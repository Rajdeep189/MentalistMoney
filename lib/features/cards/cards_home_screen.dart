import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/bank_account.dart';
import '../../models/virtual_card.dart';
import '../../providers/bank_providers.dart';
import 'card_issue_sheet.dart';
import 'card_repository.dart';
import 'widgets/virtual_card_view.dart';

class CardsHomeScreen extends ConsumerStatefulWidget {
  const CardsHomeScreen({super.key});
  @override ConsumerState<CardsHomeScreen> createState() => _CardsHomeScreenState();
}
class _CardsHomeScreenState extends ConsumerState<CardsHomeScreen> {
  final PageController pages = PageController(viewportFraction: .91);
  int selected = 0;
  bool busy = false;
  @override void dispose() { pages.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(virtualCardsProvider);
    final appearance = ref.watch(themeControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Virtual Cards'), actions: [
        IconButton(tooltip: 'Issue a virtual card', onPressed: _issue, icon: const Icon(Icons.add_card_rounded)),
      ]),
      body: cards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const Center(child: Text('Could not load cards from local storage.')),
        data: (items) => ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: 12, bottom: 110),
          children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: Text('${items.length} issued ${items.length == 1 ? 'card' : 'cards'} · Demo only', style: Theme.of(context).textTheme.bodyMedium)),
            const SizedBox(height: 14),
            SizedBox(
              height: 250,
              child: PageView.builder(
                controller: pages,
                onPageChanged: (value) => setState(() => selected = value),
                physics: const BouncingScrollPhysics(),
                itemCount: items.length + 1,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: index == items.length ? _issueCard() : VirtualCardView(card: items[index], bankName: appearance.bankName),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(items.length + 1, (i) => AnimatedContainer(duration: const Duration(milliseconds: 200), margin: const EdgeInsets.symmetric(horizontal: 3), width: i == selected ? 18 : 6, height: 6, decoration: BoxDecoration(color: i == selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant, borderRadius: BorderRadius.circular(9))))),
            if (selected < items.length) _details(items[selected]),
          ],
        ),
      ),
    );
  }

  Widget _issueCard() => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: _issue,
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant, width: 1.5)),
        child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 26, child: Icon(Icons.add_rounded, size: 30)),
          SizedBox(height: 12),
          Text('+ Issue New Virtual Card', style: TextStyle(fontWeight: FontWeight.w700)),
          SizedBox(height: 4),
          Text('Debit or credit · Local demo only'),
        ])),
      ),
    ),
  );

  Widget _details(VirtualCard card) {
    final accounts = ref.watch(bankAccountsProvider).valueOrNull ?? <BankAccount>[];
    final account = accounts.where((a) => a.id == card.accountId).firstOrNull;
    final currency = AppCurrency.values.where((c) => c.code == account?.currency).firstOrNull ?? AppCurrency.inr;
    final fmt = CurrencyFormatter(currency);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(card.label, style: Theme.of(context).textTheme.titleLarge)), IconButton(tooltip: 'Customize', onPressed: () => _edit(card), icon: const Icon(Icons.tune_rounded))]),
        Text('${card.cardType} · ${card.network} · ${card.finish}', style: Theme.of(context).textTheme.bodySmall),
        if (card.isCredit) ...[
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            _stat('Total limit', fmt.formatMinor(card.creditLimitMinor)),
            _stat('Available limit', fmt.formatMinor(card.availableLimitMinor)),
            _stat('Current due', fmt.formatMinor(card.usedBalanceMinor)),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: card.frozen || card.usedBalanceMinor <= 0 || busy ? null : () => _payBill(card, accounts), icon: const Icon(Icons.payments_outlined), label: Text(card.frozen ? 'Unfreeze to pay bill' : card.usedBalanceMinor <= 0 ? 'No current due' : 'Pay Card Bill'))),
          ]))),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: () => _freeze(card), icon: Icon(card.frozen ? Icons.lock_open_rounded : Icons.ac_unit_rounded), label: Text(card.frozen ? 'Unfreeze' : 'Freeze')),
          OutlinedButton.icon(onPressed: () => _limits(card, currency), icon: const Icon(Icons.tune), label: const Text('Spending limits')),
          OutlinedButton.icon(onPressed: () => _changePin(card), icon: const Icon(Icons.password_rounded), label: const Text('Change PIN')),
          OutlinedButton.icon(onPressed: () => _edit(card), icon: const Icon(Icons.edit_outlined), label: const Text('Customize')),
          OutlinedButton.icon(onPressed: () => _delete(card), icon: const Icon(Icons.delete_outline), label: const Text('Delete')),
        ]),
        if (account != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Linked to ${account.name} · ${account.type}', style: Theme.of(context).textTheme.bodySmall)),
        const SizedBox(height: 14),
        const Text('Tap card to flip · Tap number to reveal · Copy icon copies the fictional card number', style: TextStyle(fontSize: 12)),
      ]),
    );
  }

  Widget _stat(String label, String value) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.w600))]));

  Future<void> _issue() async {
    final result = await showModalBottomSheet<VirtualCard>(context: context, isScrollControlled: true, builder: (_) => const CardIssueSheet());
    if (!mounted || result == null) return;
    final currentLength = ref.read(virtualCardsProvider).valueOrNull?.length ?? 1;
    setState(() => selected = currentLength - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) { if (pages.hasClients) pages.animateToPage(currentLength - 1, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic); });
    await showDialog<void>(context: context, builder: (context) => AlertDialog(title: const Text('Virtual card issued'), content: const Text('Demo card PIN is 1234. You can change it from Card controls. This card is fictional and cannot be used on payment networks.'), actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))]));
  }

  Future<void> _freeze(VirtualCard card) async {
    await ref.read(virtualCardsProvider.notifier).save(card.copyWith(frozen: !card.frozen, status: card.frozen ? 'active' : 'frozen'));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(card.frozen ? 'Card unfrozen.' : 'Card frozen. Card bill payments are blocked while frozen.')));
  }

  Future<void> _edit(VirtualCard card) async {
    final label = TextEditingController(text: card.label);
    final holder = TextEditingController(text: card.cardholderName);
    final lastFour = TextEditingController(text: card.lastFour);
    var finish = card.finish;
    try {
      final save = await showDialog<bool>(context: context, builder: (dialog) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('Customize card'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: label, decoration: const InputDecoration(labelText: 'Card name')),
          TextField(controller: holder, decoration: const InputDecoration(labelText: 'Cardholder name')),
          TextField(controller: lastFour, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Last four digits')),
          DropdownButtonFormField<String>(value: finish, decoration: const InputDecoration(labelText: 'Card finish'), items: cardFinishes.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => refresh(() => finish = v ?? finish)),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Save'))],
      )));
      if (save != true || !mounted) return;
      final suffix = lastFour.text.trim();
      if (label.text.trim().isEmpty || holder.text.trim().isEmpty || !RegExp(r'^\d{4}$').hasMatch(suffix)) { _notice('Enter names and four digits.'); return; }
      final number = card.cardNumber.length == 16 ? '${card.cardNumber.substring(0, 12)}$suffix' : createDemoCardNumber(card.network, suffix);
      await ref.read(virtualCardsProvider.notifier).save(card.copyWith(label: label.text.trim(), cardholderName: holder.text.trim().toUpperCase(), lastFour: suffix, cardNumber: number, finish: finish));
    } finally { label.dispose(); holder.dispose(); lastFour.dispose(); }
  }

  Future<void> _delete(VirtualCard card) async {
    final confirm = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(title: const Text('Delete virtual card?'), content: Text('“${card.label}” and its local settings will be removed.'), actions: [TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Keep card')), FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Delete'))]));
    if (confirm == true) { await ref.read(virtualCardsProvider.notifier).remove(card.id); if (mounted) setState(() => selected = 0); }
  }

  Future<void> _changePin(VirtualCard card) async {
    final oldPin = TextEditingController(), newPin = TextEditingController(), confirmPin = TextEditingController();
    try {
      final updated = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: const Text('Change card PIN'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: oldPin, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Current PIN')),
          TextField(controller: newPin, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'New 4-digit PIN')),
          TextField(controller: confirmPin, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Confirm new PIN')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Update PIN'))],
      ));
      if (updated != true || !mounted) return;
      if (oldPin.text != card.pin || !RegExp(r'^\d{4}$').hasMatch(newPin.text) || newPin.text != confirmPin.text) { _notice('Current PIN or new PIN confirmation is invalid.'); return; }
      await ref.read(virtualCardsProvider.notifier).save(card.copyWith(pin: newPin.text));
      if (mounted) _notice('Card PIN updated locally.');
    } finally { oldPin.dispose(); newPin.dispose(); confirmPin.dispose(); }
  }

  Future<void> _limits(VirtualCard card, AppCurrency currency) async {
    var online = card.onlineLimitMinor / 100.0;
    var tap = card.tapLimitMinor / 100.0;
    var atm = card.atmLimitMinor / 100.0;
    var international = card.internationalEnabled;
    final max = 500000.0;
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (sheet) => StatefulBuilder(builder: (context, refresh) => SafeArea(child: Padding(
      padding: EdgeInsets.fromLTRB(22, 22, 22, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Spending controls', style: Theme.of(context).textTheme.titleLarge),
        _limitSlider('Online / E-com limit', online, max, currency, (value) { online = value; refresh(() {}); }, (value) => _saveLimit(card, online: (value * 100).round())),
        _limitSlider('Contactless / Tap limit', tap, max, currency, (value) { tap = value; refresh(() {}); }, (value) => _saveLimit(card, tap: (value * 100).round())),
        _limitSlider('ATM limit', atm, max, currency, (value) { atm = value; refresh(() {}); }, (value) => _saveLimit(card, atm: (value * 100).round())),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('International usage'), value: international, onChanged: (value) async { international = value; refresh(() {}); final current = _currentCard(card); await ref.read(virtualCardsProvider.notifier).save(current.copyWith(internationalEnabled: value)); }),
        const Text('Limits are local controls for the simulator; no payment terminal is connected.'),
      ]),
    ))));
  }

  Widget _limitSlider(String label, double value, double max, AppCurrency currency, ValueChanged<double> change, ValueChanged<double> save) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(label)), Text(CurrencyFormatter(currency).format(value))]),
    Slider(value: value.clamp(0, max).toDouble(), min: 0, max: max, divisions: 100, onChanged: change, onChangeEnd: save),
  ]);
  VirtualCard _currentCard(VirtualCard fallback) => ref.read(virtualCardsProvider).valueOrNull?.where((card) => card.id == fallback.id).firstOrNull ?? fallback;
  Future<void> _saveLimit(VirtualCard card, {int? online, int? tap, int? atm}) => ref.read(virtualCardsProvider.notifier).save(_currentCard(card).copyWith(onlineLimitMinor: online, tapLimitMinor: tap, atmLimitMinor: atm));

  Future<void> _payBill(VirtualCard card, List<BankAccount> accounts) async {
    final linkedAccount = accounts.where((a) => a.id == card.accountId).firstOrNull;
    final choices = accounts.where((a) => ['Savings', 'Current'].contains(a.type) && (linkedAccount == null || a.currency == linkedAccount.currency)).toList();
    final billCurrency = AppCurrency.values.where((c) => c.code == (linkedAccount?.currency ?? 'INR')).firstOrNull ?? AppCurrency.inr;
    if (choices.isEmpty) { _notice('Add a Savings or Current account to pay this bill.'); return; }
    String? accountId;
    final selectedAccount = await showModalBottomSheet<BankAccount>(context: context, builder: (sheet) => StatefulBuilder(builder: (context, refresh) => SafeArea(child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Pay credit card bill', style: Theme.of(context).textTheme.titleLarge),
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Current due: ${CurrencyFormatter(billCurrency).formatMinor(card.usedBalanceMinor)}')),
      DropdownButtonFormField<String>(value: accountId, decoration: const InputDecoration(labelText: 'Pay from account'), items: choices.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} · ${a.currency}'))).toList(), onChanged: (value) => refresh(() => accountId = value)),
      const SizedBox(height: 12),
      FilledButton(onPressed: accountId == null ? null : () => Navigator.pop(sheet, choices.firstWhere((a) => a.id == accountId)), child: const Text('Confirm bill payment')),
    ])))));
    if (selectedAccount == null || !mounted) return;
    setState(() => busy = true);
    try {
      await payCreditCardBill(ref, card: card, paymentAccount: selectedAccount);
      if (mounted) _notice('Card bill paid. Due reset to zero; account and ledger updated.');
    } catch (error) { if (mounted) _notice(error.toString().contains('Insufficient') ? 'Not enough available balance. Bill was not paid.' : error.toString().replaceFirst('Bad state: ', '')); }
    if (mounted) setState(() => busy = false);
  }

  void _notice(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

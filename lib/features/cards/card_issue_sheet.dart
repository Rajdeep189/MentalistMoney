import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/amount_parser.dart';
import '../../core/utils/id_generator.dart';
import '../../models/bank_account.dart';
import '../../models/virtual_card.dart';
import '../../providers/bank_providers.dart';
import 'card_repository.dart';

const cardFinishes = ['Metallic Obsidian', 'Brushed Titanium', 'Royal Gradient', 'Emerald Glass', 'Rose Gold'];
const cardNetworks = ['RuPay', 'Visa', 'Mastercard'];

class CardIssueSheet extends ConsumerStatefulWidget {
  const CardIssueSheet({super.key});
  @override ConsumerState<CardIssueSheet> createState() => _CardIssueSheetState();
}
class _CardIssueSheetState extends ConsumerState<CardIssueSheet> {
  final label = TextEditingController(text: 'Everyday Virtual');
  final holder = TextEditingController();
  final lastFour = TextEditingController(text: '8910');
  final creditLimit = TextEditingController(text: '100000');
  final usedBalance = TextEditingController(text: '0');
  String cardType = 'Debit', network = 'Visa', finish = cardFinishes.first;
  String? accountId;
  bool saving = false;
  @override void dispose() { label.dispose(); holder.dispose(); lastFour.dispose(); creditLimit.dispose(); usedBalance.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(bankAccountsProvider).valueOrNull ?? <BankAccount>[];
    return SafeArea(child: Padding(
      padding: EdgeInsets.fromLTRB(22, 18, 22, MediaQuery.viewInsetsOf(context).bottom + 22),
      child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Issue virtual card', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(value: cardType, decoration: const InputDecoration(labelText: 'Card type'), items: const ['Debit', 'Credit'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => cardType = v ?? cardType)),
          TextField(controller: label, maxLength: 32, decoration: const InputDecoration(labelText: 'Card label')),
          TextField(controller: holder, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Cardholder name')),
          DropdownButtonFormField<String>(value: accounts.any((a) => a.id == accountId) ? accountId : null, decoration: const InputDecoration(labelText: 'Linked account'), items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} · ${a.currency}'))).toList(), onChanged: (v) => setState(() => accountId = v)),
          TextField(controller: lastFour, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Card number last four')),
          DropdownButtonFormField<String>(value: network, decoration: const InputDecoration(labelText: 'Network badge'), items: cardNetworks.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => network = v ?? network)),
          DropdownButtonFormField<String>(value: finish, decoration: const InputDecoration(labelText: 'Finish'), items: cardFinishes.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => finish = v ?? finish)),
          if (cardType == 'Credit') ...[
            TextField(controller: creditLimit, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Credit limit')),
            TextField(controller: usedBalance, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Current used balance / due')),
          ],
          const SizedBox(height: 16),
          FilledButton(onPressed: saving ? null : () => _issue(accounts), child: Text(saving ? 'Issuing…' : 'Issue card')),
          const SizedBox(height: 4),
          const Text('Fictional card details for this offline simulator only.', textAlign: TextAlign.center),
        ],
      )),
    ));
  }

  Future<void> _issue(List<BankAccount> accounts) async {
    final account = accounts.where((a) => a.id == accountId).firstOrNull;
    final last = lastFour.text.trim();
    final limit = parseMinor(creditLimit.text);
    final used = parseMinor(usedBalance.text);
    if (label.text.trim().isEmpty || holder.text.trim().isEmpty || account == null || !RegExp(r'^\d{4}$').hasMatch(last)) {
      _error('Enter a label, cardholder, account and four card digits.'); return;
    }
    if (cardType == 'Credit' && (limit == null || limit <= 0 || used == null || used > limit)) {
      _error('Enter a positive credit limit and used balance within that limit.'); return;
    }
    setState(() => saving = true);
    final now = DateTime.now();
    final card = VirtualCard(
      id: IdGenerator.create(), accountId: account.id, label: label.text.trim(), lastFour: last,
      status: 'active', cardNumber: createDemoCardNumber(network, last), cardholderName: holder.text.trim().toUpperCase(),
      expiryMonth: now.month, expiryYear: now.year + 4, cvv: createDemoCvv(), network: network,
      cardType: cardType, finish: finish, onlineLimitMinor: 5000000, tapLimitMinor: 1000000,
      atmLimitMinor: 2000000, creditLimitMinor: cardType == 'Credit' ? limit! : 0,
      usedBalanceMinor: cardType == 'Credit' ? used! : 0, pin: '1234',
    );
    try {
      await ref.read(virtualCardsProvider.notifier).save(card);
      if (mounted) Navigator.pop(context, card);
    } catch (_) { if (mounted) { setState(() => saving = false); _error('Could not issue card to local storage.'); } }
  }
  void _error(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

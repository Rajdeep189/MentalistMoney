import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/amount_parser.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/id_generator.dart';
import '../../models/bank_account.dart';
import '../../providers/bank_providers.dart';
import '../../providers/session_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}
class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int step = 0;
  bool lock = true, busy = false;
  AppCurrency currency = AppCurrency.inr;
  final name = TextEditingController(), bank = TextEditingController(text: 'Vaulta'), accountName = TextEditingController(), balance = TextEditingController(), last4 = TextEditingController(), ifsc = TextEditingController(), pin = TextEditingController(), confirm = TextEditingController();
  @override
  void dispose() { for (final c in [name, bank, accountName, balance, last4, ifsc, pin, confirm]) { c.dispose(); } super.dispose(); }
  void error(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  Future<void> next() async {
    if (step == 0 && (name.text.trim().isEmpty || bank.text.trim().isEmpty)) { error('Please enter your name and bank name.'); return; }
    if (step == 1 && (accountName.text.trim().isEmpty || parseMinor(balance.text) == null || (last4.text.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(last4.text)) || (ifsc.text.isNotEmpty && !RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch(ifsc.text)))) { error('Enter an account name, balance, four digits and an optional valid IFSC.'); return; }
    if (step < 2) { setState(() => step++); return; }
    if (!RegExp(r'^\d{4}$').hasMatch(pin.text) || pin.text != confirm.text) { error('Enter and confirm the same 4-digit MPIN.'); return; }
    setState(() => busy = true);
    try {
      final suffix = last4.text.isEmpty ? IdGenerator.create().codeUnits.take(4).map((n) => (n % 10).toString()).join() : last4.text;
      // Fixed ID makes a retry safe if setup is interrupted between writes.
      final account = BankAccount(id: 'primary', name: accountName.text.trim(), accountNumber: '10000000$suffix', currency: currency.code, balanceMinor: parseMinor(balance.text)!, ifsc: ifsc.text.toUpperCase(), isPrimary: true);
      await ref.read(bankAccountsProvider.notifier).save(account);
      await ref.read(themeControllerProvider.notifier).setBankName(bank.text);
      await ref.read(themeControllerProvider.notifier).setCurrency(currency);
      await ref.read(sessionProvider.notifier).finish(name: name.text.trim(), pin: pin.text, lock: lock);
    } catch (_) { if (mounted) error('Could not save setup locally. Please try again.'); }
    if (mounted) setState(() => busy = false);
  }
  Widget field(TextEditingController c, String label, {bool numeric = false, bool secret = false, int? max}) => Padding(padding: const EdgeInsets.only(bottom: 16), child: TextField(controller: c, obscureText: secret, maxLength: max, keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: step > 0 ? BackButton(onPressed: () => setState(() => step--)) : null, title: const Text('Set up your demo bank')),
    body: SafeArea(child: ListView(physics: const BouncingScrollPhysics(), padding: const EdgeInsets.all(24), children: [
      LinearProgressIndicator(value: (step + 1) / 3), const SizedBox(height: 28),
      Text(['Make it yours', 'Your first account', 'Secure your demo'][step], style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8), Text('Step ${step + 1} of 3 · All data stays on this device'), const SizedBox(height: 24),
      AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: Column(key: ValueKey(step), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (step == 0) ...[field(name, 'Full name'), field(bank, 'Bank name'), DropdownButtonFormField<AppCurrency>(value: currency, decoration: const InputDecoration(labelText: 'Currency', border: OutlineInputBorder()), items: AppCurrency.values.map((e) => DropdownMenuItem(value: e, child: Text('${e.symbol} ${e.code}'))).toList(), onChanged: (v) => setState(() => currency = v ?? currency))],
        if (step == 1) ...[field(accountName, 'Account name'), field(balance, 'Initial demo balance', numeric: true), field(last4, 'Last 4 digits (optional)', numeric: true, max: 4), field(ifsc, 'IFSC (optional)', max: 11), const Text('The account number is simulated; no real banking connection is made.')],
        if (step == 2) ...[field(pin, 'Create 4-digit MPIN', numeric: true, secret: true, max: 4), field(confirm, 'Confirm MPIN', numeric: true, secret: true, max: 4), SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Lock on app launch'), value: lock, onChanged: (v) => setState(() => lock = v)), const Text('This demo lock is not a substitute for device security.')],
      ])), const SizedBox(height: 28), FilledButton(onPressed: busy ? null : next, child: Text(busy ? 'Saving…' : step == 2 ? 'Start banking demo' : 'Continue')),
    ])),
  );
}

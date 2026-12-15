import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_themes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/bank_account.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

/// Bottom sheet for bill payments (Recharge, TV Cable, Electricity…).
/// Records a real debit transaction against the selected account.
class QuickPaySheet extends ConsumerStatefulWidget {
  final String title;
  final IconData icon;
  final String category;

  const QuickPaySheet({
    super.key,
    required this.title,
    required this.icon,
    required this.category,
  });

  @override
  ConsumerState<QuickPaySheet> createState() => _QuickPaySheetState();
}

class _QuickPaySheetState extends ConsumerState<QuickPaySheet> {
  final _amountController = TextEditingController();
  BankAccount? _account;
  bool _saving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final amount = CurrencyFormatter.parse(_amountController.text);
    final account = _account;
    if (amount == null || amount <= 0) {
      _toast('Enter a valid amount.');
      return;
    }
    if (account == null) {
      _toast('Select an account first.');
      return;
    }
    if (amount > account.balance) {
      _toast('Insufficient balance in ${account.name}.');
      return;
    }

    setState(() => _saving = true);
    await ref.read(transactionsProvider.notifier).record(
          accountId: account.id!,
          title: widget.title,
          subtitle: 'Bill payment',
          category: widget.category,
          amount: amount,
          isCredit: false,
          paymentMethod: 'Bill Pay',
        );
    await Haptics.success();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.title} paid successfully.')),
      );
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final accounts = ref.watch(accountsProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;
    _account ??= ref.watch(primaryAccountProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(widget.icon, color: theme.accent, size: 22),
                ),
                const SizedBox(width: 12),
                Text(
                  widget.title,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Pay from',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.inkMuted,
              ),
            ),
            DropdownButton<BankAccount>(
              value: _account,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              dropdownColor: theme.cardElevated,
              items: [
                for (final account in accounts)
                  DropdownMenuItem(
                    value: account,
                    child: Text(
                      '${account.name} · ${CurrencyFormatter.format(account.balance, currencyCode)}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.ink),
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _account = value),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700, fontSize: 18),
              decoration: const InputDecoration(
                labelText: 'Amount',
                hintText: '0.00',
                prefixIcon: Icon(Icons.payments_rounded),
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Pay now',
              theme: theme,
              onPressed: _pay,
              loading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

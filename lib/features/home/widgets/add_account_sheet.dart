import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_themes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/bank_account.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/cards_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../models/virtual_card.dart';

/// Bottom sheet to open a new account (and auto-issue its virtual card).
class AddAccountSheet extends ConsumerStatefulWidget {
  const AddAccountSheet({super.key});

  @override
  ConsumerState<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends ConsumerState<AddAccountSheet> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  AccountType _type = AccountType.savings;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _toast('Give the account a name.');
      return;
    }
    final balance = CurrencyFormatter.parse(_balanceController.text) ?? 0;

    setState(() => _saving = true);
    final account = await ref.read(accountsProvider.notifier).add(
          BankAccount(
            name: name,
            type: _type,
            balance: balance,
            accountNumber: IdGenerator.accountNumber(),
            ifsc: 'VLTN0000001',
            tagColor: IdGenerator.randomColor(),
            isPrimary: false,
          ),
        );

    final holder = ref.read(settingsProvider).userName.toUpperCase();
    await ref.read(cardsProvider.notifier).add(
          VirtualCard(
            linkedAccountId: account.id!,
            holderName: holder.isEmpty ? 'VAULTA MEMBER' : holder,
            cardNumber: IdGenerator.cardNumber('visa'),
            expiry: IdGenerator.expiry(),
            cvv: IdGenerator.cvv(),
            network: CardNetwork.visa,
            cardType: CardType.debit,
            balanceOrUsed: balance,
            monthlyLimit: 3600,
            overallLimit: 3600,
            wifiLimit: 1000,
            atmLimit: 500,
            pin: IdGenerator.pin(),
          ),
        );

    await Haptics.success();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name opened with a new virtual card.')),
      );
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);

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
            Text(
              'New account',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                labelText: 'Account name',
                hintText: 'e.g. Travel Wallet',
                prefixIcon: Icon(Icons.account_balance_rounded),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              children: [
                for (final type in AccountType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) {
                      Haptics.selection();
                      setState(() => _type = type);
                    },
                    selectedColor: theme.accent,
                    labelStyle: TextStyle(
                      color: _type == type ? theme.onAccent : theme.inkMuted,
                      fontWeight: FontWeight.w700,
                    ),
                    backgroundColor: theme.card,
                    side: BorderSide(color: theme.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                labelText: 'Opening balance',
                hintText: '0.00',
                prefixIcon: Icon(Icons.payments_rounded),
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Create account',
              theme: theme,
              onPressed: _create,
              loading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

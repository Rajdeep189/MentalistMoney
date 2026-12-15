import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/section_header.dart';
import '../../models/bank_account.dart';
import '../../models/beneficiary.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/beneficiaries_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';

/// Transfer tab: move money between your own accounts or pay a beneficiary.
/// Everything is local — transactions mutate real account balances in SQLite.
class TransferScreen extends ConsumerStatefulWidget {
  const TransferScreen({super.key});

  @override
  ConsumerState<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<TransferScreen> {
  bool _selfMode = true;
  BankAccount? _from;
  BankAccount? _to;
  Beneficiary? _beneficiary;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = CurrencyFormatter.parse(_amountController.text);
    if (amount == null || amount <= 0) {
      _toast('Enter a valid amount.');
      return;
    }
    final from = _from;
    if (from == null) {
      _toast('Select the source account.');
      return;
    }
    if (amount > from.balance) {
      _toast('Insufficient balance in ${from.name}.');
      return;
    }

    setState(() => _saving = true);

    if (_selfMode) {
      final to = _to;
      if (to == null) {
        _toast('Select the destination account.');
        setState(() => _saving = false);
        return;
      }
      if (to.id == from.id) {
        _toast('Source and destination must differ.');
        setState(() => _saving = false);
        return;
      }
      await ref.read(transactionsProvider.notifier).transferBetweenAccounts(
            fromAccountId: from.id!,
            toAccountId: to.id!,
            amount: amount,
            note: _noteController.text.trim(),
          );
    } else {
      final beneficiary = _beneficiary;
      if (beneficiary == null) {
        _toast('Select a beneficiary.');
        setState(() => _saving = false);
        return;
      }
      await ref.read(transactionsProvider.notifier).record(
            accountId: from.id!,
            title: beneficiary.name,
            subtitle: beneficiary.upiId.isNotEmpty ? beneficiary.upiId : 'Beneficiary transfer',
            category: 'Transfer',
            amount: amount,
            isCredit: false,
            paymentMethod: 'UPI',
            note: _noteController.text.trim(),
          );
    }

    await Haptics.success();
    _amountController.clear();
    _noteController.clear();
    setState(() => _saving = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Transfer complete.'),
          action: SnackBarAction(
            label: 'View receipt',
            onPressed: () {
              final all = ref.read(transactionsProvider);
              if (all.isNotEmpty && all.first.id != null) {
                context.push('/receipt/${all.first.id}');
              }
            },
          ),
        ),
      );
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openAddBeneficiary() {
    final nameController = TextEditingController();
    final upiController = TextEditingController();
    final theme = ref.read(vaultaThemeProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Consumer(
            builder: (context, ref, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New beneficiary',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: upiController,
                  decoration: const InputDecoration(
                    labelText: 'UPI ID (optional)',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Save beneficiary',
                  theme: theme,
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    final b = await ref.read(beneficiariesProvider.notifier).add(
                          Beneficiary(
                            name: name,
                            upiId: upiController.text.trim(),
                            avatarColor: 0xFF2F74FF,
                          ),
                        );
                    await Haptics.success();
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                      setState(() {
                        _beneficiary = b;
                        _selfMode = false;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final accounts = ref.watch(accountsProvider);
    final beneficiaries = ref.watch(beneficiariesProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;

    _from ??= ref.watch(primaryAccountProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Text(
            'Transfer',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: theme.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 18),

          // Mode toggle: Self / Beneficiary
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Between accounts',
                    selected: _selfMode,
                    theme: theme,
                    onTap: () {
                      Haptics.selection();
                      setState(() => _selfMode = true);
                    },
                  ),
                ),
                Expanded(
                  child: _ModeTab(
                    label: 'To beneficiary',
                    selected: !_selfMode,
                    theme: theme,
                    onTap: () {
                      Haptics.selection();
                      setState(() => _selfMode = false);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // From account
          GlassCard(
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'From',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.inkMuted),
                ),
                const SizedBox(height: 8),
                DropdownButton<BankAccount>(
                  value: _from,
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
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.ink),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _from = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // To
          GlassCard(
            theme: theme,
            child: _selfMode
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'To',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.inkMuted),
                      ),
                      const SizedBox(height: 8),
                      DropdownButton<BankAccount>(
                        value: _to,
                        isExpanded: true,
                        underline: const SizedBox.shrink(),
                        dropdownColor: theme.cardElevated,
                        items: [
                          for (final account in accounts.where((a) => a.id != _from?.id))
                            DropdownMenuItem(
                              value: account,
                              child: Text(
                                '${account.name} · ${CurrencyFormatter.format(account.balance, currencyCode)}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.ink),
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() => _to = value),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Beneficiary',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.inkMuted),
                            ),
                          ),
                          GestureDetector(
                            onTap: _openAddBeneficiary,
                            child: Text(
                              '+ Add new',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.accent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (beneficiaries.isEmpty)
                        Text(
                          'No beneficiaries yet — add one to send money.',
                          style: TextStyle(fontSize: 13, color: theme.inkMuted),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final b in beneficiaries)
                              GestureDetector(
                                onTap: () {
                                  Haptics.selection();
                                  setState(() => _beneficiary = b);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _beneficiary?.id == b.id
                                        ? theme.accent.withValues(alpha: 0.15)
                                        : theme.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _beneficiary?.id == b.id
                                          ? theme.accent
                                          : theme.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor: Color(b.avatarColor),
                                        child: Text(
                                          b.name.isNotEmpty ? b.name[0].toUpperCase() : '?',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        b.name,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: theme.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),

          // Amount + note
          GlassCard(
            theme: theme,
            child: Column(
              children: [
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                    color: theme.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 26,
                    letterSpacing: -0.5,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.payments_rounded, color: theme.accent),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  style: TextStyle(color: theme.ink),
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g. Rent, dinner, pocket money…',
                    prefixIcon: Icon(Icons.edit_note_rounded),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: _selfMode ? 'Transfer now' : 'Send money',
            theme: theme,
            onPressed: _submit,
            loading: _saving,
            icon: Icons.arrow_forward_rounded,
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VaultaTheme theme;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? theme.cta : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? theme.onCta : theme.inkMuted,
          ),
        ),
      ),
    );
  }
}

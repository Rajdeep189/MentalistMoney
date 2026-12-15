import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/progress_ring.dart';
import '../../models/debt_item.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/debts_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';

/// Debts & installments: track EMIs/loans, pay installments, see progress.
class DebtsScreen extends ConsumerWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final debts = ref.watch(debtsProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;

    return Scaffold(
      body: Stack(
        children: [
          MeshBackground(theme: theme),
          SafeArea(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              children: [
                Row(
                  children: [
                    _BackButton(theme: theme),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Debts & EMIs',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.ink, letterSpacing: -0.4),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _openAddSheet(context, ref, theme),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: theme.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.border),
                        ),
                        child: Icon(Icons.add_rounded, color: theme.ink, size: 24),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (debts.isEmpty)
                  EmptyState(
                    icon: Icons.account_balance_rounded,
                    title: 'No debts or EMIs',
                    subtitle: 'Track loans, installments and payment schedules here.',
                    theme: theme,
                    actionLabel: 'Add a plan',
                    onAction: () => _openAddSheet(context, ref, theme),
                  )
                else
                  for (final debt in debts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _DebtCard(
                        theme: theme,
                        debt: debt,
                        currencyCode: currencyCode,
                        onPay: () => _payInstallment(context, ref, debt),
                        onDelete: () => ref.read(debtsProvider.notifier).remove(debt.id!),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _payInstallment(BuildContext context, WidgetRef ref, DebtItem debt) async {
    final accounts = ref.read(accountsProvider);
    if (accounts.isEmpty) return;

    // Record the installment payment as a real debit.
    await ref.read(transactionsProvider.notifier).record(
          accountId: debt.linkedAccountId,
          title: '${debt.title} — installment',
          subtitle: 'Debt payment',
          category: 'Debt',
          amount: debt.installmentAmount,
          isCredit: false,
          paymentMethod: 'Auto Debit',
        );
    await ref.read(debtsProvider.notifier).payInstallment(debt.id!);
    await Haptics.success();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Installment paid for ${debt.title}.')),
      );
    }
  }

  void _openAddSheet(BuildContext context, WidgetRef ref, VaultaTheme theme) {
    final titleController = TextEditingController();
    final totalController = TextEditingController();
    final emiController = TextEditingController();
    final countController = TextEditingController(text: '12');
    DebtFrequency frequency = DebtFrequency.monthly;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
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
                Text('New debt plan', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink)),
                const SizedBox(height: 16),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g. Car loan', prefixIcon: Icon(Icons.title_rounded)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: totalController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Total amount', prefixIcon: Icon(Icons.payments_rounded)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emiController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Installment amount', prefixIcon: Icon(Icons.repeat_rounded)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: countController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Total installments', prefixIcon: Icon(Icons.tag_rounded)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in DebtFrequency.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: frequency == f,
                        onSelected: (_) {
                          Haptics.selection();
                          setSheetState(() => frequency = f);
                        },
                        selectedColor: theme.accent,
                        labelStyle: TextStyle(
                          color: frequency == f ? theme.onAccent : theme.inkMuted,
                          fontWeight: FontWeight.w700,
                        ),
                        backgroundColor: theme.card,
                        side: BorderSide(color: theme.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Create plan',
                  theme: theme,
                  onPressed: () async {
                    final total = CurrencyFormatter.parse(totalController.text) ?? 0;
                    final emi = CurrencyFormatter.parse(emiController.text) ?? 0;
                    final count = int.tryParse(countController.text.trim()) ?? 12;
                    if (titleController.text.trim().isEmpty || total <= 0 || emi <= 0) return;

                    final accounts = ref.read(accountsProvider);
                    await ref.read(debtsProvider.notifier).add(
                          DebtItem(
                            title: titleController.text.trim(),
                            totalAmount: total,
                            installmentAmount: emi,
                            paidInstallments: 0,
                            totalInstallments: count,
                            dueDate: DateTime.now().add(const Duration(days: 30)),
                            frequency: frequency,
                            linkedAccountId: accounts.isNotEmpty ? accounts.first.id! : 0,
                            accentColor: 0xFF2F74FF,
                          ),
                        );
                    await Haptics.success();
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  final VaultaTheme theme;
  final DebtItem debt;
  final String currencyCode;
  final VoidCallback onPay;
  final VoidCallback onDelete;

  const _DebtCard({
    required this.theme,
    required this.debt,
    required this.currencyCode,
    required this.onPay,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final progress = debt.totalInstallments > 0
        ? debt.paidInstallments / debt.totalInstallments
        : 0.0;
    final due = DateFormat('dd MMM yyyy').format(debt.dueDate);
    final isDone = debt.paidInstallments >= debt.totalInstallments;

    return GlassCard(
      theme: theme,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                progress: progress.clamp(0.0, 1.0),
                size: 52,
                strokeWidth: 5,
                trackColor: theme.border,
                startColor: Color(debt.accentColor),
                endColor: theme.progressEnd,
                child: Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: theme.ink),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt.title,
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: theme.ink),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${debt.paidInstallments}/${debt.totalInstallments} installments · ${debt.frequency.label}',
                      style: TextStyle(fontSize: 11.5, color: theme.inkMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz_rounded, color: theme.inkFaint),
                color: theme.cardElevated,
                onSelected: (value) {
                  if (value == 'delete') {
                    Haptics.light();
                    onDelete();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete plan', style: TextStyle(color: theme.danger)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Installment', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.format(debt.installmentAmount, currencyCode),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: theme.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.format(debt.totalAmount, currencyCode),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: theme.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Next due', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 2),
                    Text(
                      due,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isDone)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.successBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: theme.success, size: 18),
                  const SizedBox(width: 8),
                  Text('Plan completed', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.success)),
                ],
              ),
            )
          else
            PrimaryButton(
              label: 'Pay installment',
              theme: theme,
              onPressed: onPay,
            ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VaultaTheme theme;

  const _BackButton({required this.theme});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/more');
        }
      },
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: theme.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.border),
        ),
        child: Icon(Icons.arrow_back_rounded, color: theme.ink, size: 22),
      ),
    );
  }
}

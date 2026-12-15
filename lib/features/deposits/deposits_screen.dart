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
import '../../models/deposit_plan.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/deposits_provider.dart';
import '../../providers/settings_provider.dart';

/// Deposits: fixed (FD) and recurring (RD) plans with maturity math.
class DepositsScreen extends ConsumerWidget {
  const DepositsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final deposits = ref.watch(depositsProvider);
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
                        'Deposits',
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
                if (deposits.isEmpty)
                  EmptyState(
                    icon: Icons.savings_rounded,
                    title: 'No deposit plans',
                    subtitle: 'Create fixed or recurring deposits and watch them compound.',
                    theme: theme,
                    actionLabel: 'New deposit',
                    onAction: () => _openAddSheet(context, ref, theme),
                  )
                else
                  for (final deposit in deposits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _DepositCard(
                        theme: theme,
                        deposit: deposit,
                        currencyCode: currencyCode,
                        onDelete: () {
                          Haptics.light();
                          ref.read(depositsProvider.notifier).remove(deposit.id!);
                        },
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openAddSheet(BuildContext context, WidgetRef ref, VaultaTheme theme) {
    DepositType type = DepositType.fd;
    final principalController = TextEditingController();
    final rateController = TextEditingController(text: '7.0');
    final tenureController = TextEditingController(text: '12');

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
                Text('New deposit', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in DepositType.values)
                      ChoiceChip(
                        label: Text(t == DepositType.fd ? 'Fixed (FD)' : 'Recurring (RD)'),
                        selected: type == t,
                        onSelected: (_) {
                          Haptics.selection();
                          setSheetState(() => type = t);
                        },
                        selectedColor: theme.accent,
                        labelStyle: TextStyle(
                          color: type == t ? theme.onAccent : theme.inkMuted,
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
                  controller: principalController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: type == DepositType.fd ? 'Principal amount' : 'Monthly installment',
                    prefixIcon: const Icon(Icons.payments_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: rateController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Interest rate %', prefixIcon: Icon(Icons.percent_rounded)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tenureController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Tenure (months)', prefixIcon: Icon(Icons.calendar_month_rounded)),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Create deposit',
                  theme: theme,
                  onPressed: () async {
                    final principal = CurrencyFormatter.parse(principalController.text) ?? 0;
                    final rate = double.tryParse(rateController.text.trim()) ?? 0;
                    final tenure = int.tryParse(tenureController.text.trim()) ?? 12;
                    if (principal <= 0 || tenure <= 0) return;

                    final accounts = ref.read(accountsProvider);
                    await ref.read(depositsProvider.notifier).add(
                          DepositPlan(
                            type: type,
                            principal: principal,
                            rate: rate,
                            tenureMonths: tenure,
                            startDate: DateTime.now(),
                            linkedAccountId: accounts.isNotEmpty ? accounts.first.id! : 0,
                            installmentsPaid: 0,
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

class _DepositCard extends StatelessWidget {
  final VaultaTheme theme;
  final DepositPlan deposit;
  final String currencyCode;
  final VoidCallback onDelete;

  const _DepositCard({
    required this.theme,
    required this.deposit,
    required this.currencyCode,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final maturity = deposit.maturityValue;
    final now = DateTime.now();
    final elapsedMonths = ((now.year - deposit.startDate.year) * 12 +
            now.month -
            deposit.startDate.month)
        .clamp(0, deposit.tenureMonths);
    final progress = deposit.tenureMonths > 0 ? elapsedMonths / deposit.tenureMonths : 0.0;
    final maturesOn = DateFormat('dd MMM yyyy').format(
      DateTime(
        deposit.startDate.year,
        deposit.startDate.month + deposit.tenureMonths,
        deposit.startDate.day,
      ),
    );

    return GlassCard(
      theme: theme,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (deposit.type == DepositType.fd ? theme.accent : theme.info).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  deposit.type == DepositType.fd
                      ? Icons.lock_rounded
                      : Icons.repeat_rounded,
                  color: deposit.type == DepositType.fd ? theme.accent : theme.info,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deposit.type == DepositType.fd ? 'Fixed Deposit' : 'Recurring Deposit',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: theme.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${deposit.rate.toStringAsFixed(1)}% · ${deposit.tenureMonths} months · matures $maturesOn',
                      style: TextStyle(fontSize: 11, color: theme.inkMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDelete,
                child: Icon(Icons.delete_outline_rounded, color: theme.danger, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ProgressRing(
                progress: progress.clamp(0.0, 1.0),
                size: 58,
                strokeWidth: 6,
                trackColor: theme.border,
                startColor: theme.progressStart,
                endColor: theme.progressEnd,
                child: Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: theme.ink),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Maturity amount', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 3),
                    StyledAmountText(
                      amount: maturity,
                      currencyCode: currencyCode,
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: theme.ink),
                      decimalScale: 0.62,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      deposit.type == DepositType.fd
                          ? 'Principal ${CurrencyFormatter.format(deposit.principal, currencyCode)}'
                          : 'Monthly ${CurrencyFormatter.format(deposit.principal, currencyCode)} × ${deposit.tenureMonths}',
                      style: TextStyle(fontSize: 11, color: theme.inkMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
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

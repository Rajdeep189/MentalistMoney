import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/id_generator.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/beneficiary.dart';
import '../../models/debt_item.dart';
import '../../models/deposit_plan.dart';
import '../../models/invoice_item.dart';
import '../../models/savings_box.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/beneficiaries_provider.dart';
import '../../providers/boxes_provider.dart';
import '../../providers/debts_provider.dart';
import '../../providers/deposits_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/transactions_provider.dart';

/// Sandbox: opt-in demo-data generators so the UI can be explored with
/// realistic content. Nothing here runs automatically — the app always
/// starts clean; the user chooses exactly what to generate.
class SandboxScreen extends ConsumerStatefulWidget {
  const SandboxScreen({super.key});

  @override
  ConsumerState<SandboxScreen> createState() => _SandboxScreenState();
}

class _SandboxScreenState extends ConsumerState<SandboxScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() task, String doneMessage) async {
    if (_busy) return;
    setState(() => _busy = true);
    await task();
    await Haptics.success();
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(doneMessage)),
      );
    }
  }

  Future<void> _generateTransactions() async {
    final accounts = ref.read(accountsProvider);
    if (accounts.isEmpty) return;
    final random = math.Random();
    const titles = [
      ['Grocery Store', 'Groceries', 'Card'],
      ['Netflix Family', 'Entertainment', 'UPI'],
      ['Salary Credit', 'Income', 'NEFT'],
      ['Coffee Shop', 'Food & Dining', 'UPI'],
      ['Metro Recharge', 'Transport', 'UPI'],
      ['Electricity Bill', 'Bills & Utilities', 'Bill Pay'],
      ['Pharmacy', 'Health', 'Card'],
      ['Online Shopping', 'Shopping', 'Card'],
    ];

    for (var i = 0; i < 18; i++) {
      final entry = titles[random.nextInt(titles.length)];
      final isCredit = entry[1] == 'Income';
      await ref.read(transactionsProvider.notifier).record(
            accountId: accounts[random.nextInt(accounts.length)].id!,
            title: entry[0],
            subtitle: 'Sandbox entry',
            category: entry[1],
            amount: (random.nextInt(4800) + 120).toDouble(),
            isCredit: isCredit,
            paymentMethod: entry[2],
          );
    }
  }

  Future<void> _generateSavingsBoxes() async {
    final accounts = ref.read(accountsProvider);
    if (accounts.isEmpty) return;
    final boxes = [
      ('New Laptop', 90000, 32500, 0xFF2F74FF),
      ('Goa Trip', 45000, 18200, 0xFFF59E0B),
      ('Emergency Fund', 200000, 74000, 0xFF22C55E),
    ];
    for (final entry in boxes) {
      await ref.read(boxesProvider.notifier).add(
            SavingsBox(
              name: entry.$1,
              targetAmount: entry.$2.toDouble(),
              savedAmount: entry.$3.toDouble(),
              iconCode: Icons.savings_rounded.codePoint,
              tagColor: entry.$4,
              linkedAccountId: accounts.first.id!,
            ),
          );
    }
  }

  Future<void> _generateDebts() async {
    final accounts = ref.read(accountsProvider);
    if (accounts.isEmpty) return;
    await ref.read(debtsProvider.notifier).add(
          DebtItem(
            title: 'Laptop EMI',
            totalAmount: 72000,
            installmentAmount: 6000,
            paidInstallments: 3,
            totalInstallments: 12,
            dueDate: DateTime.now().add(const Duration(days: 12)),
            frequency: DebtFrequency.monthly,
            linkedAccountId: accounts.first.id!,
            accentColor: 0xFF2F74FF,
          ),
        );
    await ref.read(debtsProvider.notifier).add(
          DebtItem(
            title: 'Family Loan',
            totalAmount: 150000,
            installmentAmount: 12500,
            paidInstallments: 4,
            totalInstallments: 12,
            dueDate: DateTime.now().add(const Duration(days: 25)),
            frequency: DebtFrequency.monthly,
            linkedAccountId: accounts.first.id!,
            accentColor: 0xFFF43F5E,
          ),
        );
  }

  Future<void> _generateInvoices() async {
    await ref.read(invoicesProvider.notifier).add(
          InvoiceItem(
            invoiceCode: IdGenerator.invoiceCode(),
            issuedDate: DateTime.now(),
            dueDate: DateTime.now().add(const Duration(days: 14)),
            autoReminderNote: 'Reminder 2 days before due date',
            fromName: 'Vaulta Studio',
            forName: 'Acme Pvt Ltd',
            lineItems: const [
              InvoiceLineItem(description: 'UI design', quantity: 1, unitPrice: 48000),
            ],
            taxPercent: 18,
            totalAmount: 56640,
            status: InvoiceStatus.pending,
          ),
        );
  }

  Future<void> _generateDeposits() async {
    final accounts = ref.read(accountsProvider);
    if (accounts.isEmpty) return;
    await ref.read(depositsProvider.notifier).add(
          DepositPlan(
            type: DepositType.fd,
            principal: 100000,
            rate: 7.1,
            tenureMonths: 12,
            startDate: DateTime.now().subtract(const Duration(days: 90)),
            linkedAccountId: accounts.first.id!,
            installmentsPaid: 3,
          ),
        );
    await ref.read(depositsProvider.notifier).add(
          DepositPlan(
            type: DepositType.rd,
            principal: 5000,
            rate: 6.8,
            tenureMonths: 24,
            startDate: DateTime.now().subtract(const Duration(days: 60)),
            linkedAccountId: accounts.first.id!,
            installmentsPaid: 2,
          ),
        );
  }

  Future<void> _generateBeneficiaries() async {
    const people = [
      ('Aarav Sharma', 'aarav@okaxis', 0xFF2F74FF),
      ('Priya Nair', 'priya@oksbi', 0xFFF43F5E),
      ('Rohan Gupta', 'rohan@okhdfc', 0xFF22C55E),
    ];
    for (final person in people) {
      await ref.read(beneficiariesProvider.notifier).add(
            Beneficiary(
              name: person.$1,
              upiId: person.$2,
              avatarColor: person.$3,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final hasAccounts = ref.watch(accountsProvider).isNotEmpty;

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
                    GestureDetector(
                      onTap: () {
                        if (context.canPop()) context.pop();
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
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Sandbox',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: theme.ink,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Generators for exploring the app with realistic data. Everything is created locally and can be erased from Settings.',
                  style: TextStyle(fontSize: 13, color: theme.inkMuted, height: 1.5),
                ),
                const SizedBox(height: 20),
                if (!hasAccounts)
                  GlassCard(
                    theme: theme,
                    child: Text(
                      'Open at least one account first — generators need somewhere to park the data.',
                      style: TextStyle(fontSize: 13.5, color: theme.ink, height: 1.5),
                    ),
                  )
                else ...[
                  _SandboxTile(
                    theme: theme,
                    icon: Icons.receipt_long_rounded,
                    title: 'Random transactions',
                    subtitle: '18 sample payments & credits across your accounts',
                    enabled: !_busy,
                    onTap: () => _run(_generateTransactions, '18 transactions generated.'),
                  ),
                  _SandboxTile(
                    theme: theme,
                    icon: Icons.savings_rounded,
                    title: 'Savings boxes',
                    subtitle: 'Laptop, trip & emergency-fund goals',
                    enabled: !_busy,
                    onTap: () => _run(_generateSavingsBoxes, 'Savings boxes created.'),
                  ),
                  _SandboxTile(
                    theme: theme,
                    icon: Icons.account_balance_rounded,
                    title: 'Debts & EMIs',
                    subtitle: 'Two installment plans with progress',
                    enabled: !_busy,
                    onTap: () => _run(_generateDebts, 'Debt plans created.'),
                  ),
                  _SandboxTile(
                    theme: theme,
                    icon: Icons.description_rounded,
                    title: 'Invoice',
                    subtitle: 'A pending invoice with tax & line items',
                    enabled: !_busy,
                    onTap: () => _run(_generateInvoices, 'Invoice created.'),
                  ),
                  _SandboxTile(
                    theme: theme,
                    icon: Icons.trending_up_rounded,
                    title: 'Deposits (FD / RD)',
                    subtitle: 'One fixed + one recurring deposit plan',
                    enabled: !_busy,
                    onTap: () => _run(_generateDeposits, 'Deposit plans created.'),
                  ),
                  _SandboxTile(
                    theme: theme,
                    icon: Icons.people_rounded,
                    title: 'Beneficiaries',
                    subtitle: 'Three saved payees for quick transfers',
                    enabled: !_busy,
                    onTap: () => _run(_generateBeneficiaries, 'Beneficiaries saved.'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SandboxTile extends StatelessWidget {
  final VaultaTheme theme;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _SandboxTile({
    required this.theme,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        theme: theme,
        onTap: enabled ? onTap : null,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: theme.accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: theme.ink),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: theme.inkMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.add_circle_outline_rounded, color: theme.accent, size: 22),
          ],
        ),
      ),
    );
  }
}

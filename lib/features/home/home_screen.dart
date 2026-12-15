import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../providers/accounts_provider.dart';
import '../../providers/cards_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';
import 'widgets/add_account_sheet.dart';
import 'widgets/card_visual.dart';
import 'widgets/quick_pay_sheet.dart';
import 'widgets/transaction_tile.dart';

/// Vaulta home dashboard: greeting, total balance, card carousel,
/// quick actions grid, and the recent transaction feed.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final settings = ref.watch(settingsProvider);
    final accounts = ref.watch(accountsProvider);
    final cards = ref.watch(cardsProvider);
    final transactions = ref.watch(transactionsProvider);
    final totalBalance = ref.watch(totalBalanceProvider);
    final currencyCode = settings.currencyCode;

    final recent = transactions.take(6).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          // ── Greeting row ──────────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [theme.accent, theme.accentSoft]),
                ),
                child: Center(
                  child: Text(
                    settings.userName.isNotEmpty
                        ? settings.userName[0].toUpperCase()
                        : 'V',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${settings.userName.isNotEmpty ? settings.userName : 'there'}!',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: theme.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      settings.appName,
                      style: TextStyle(fontSize: 12, color: theme.inkMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  Haptics.light();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No new notifications.')),
                  );
                },
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.border),
                  ),
                  child: Icon(Icons.notifications_none_rounded, color: theme.ink, size: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ── Total balance ─────────────────────────────────────────────
          Text(
            'Total Balance',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.inkMuted),
          ),
          const SizedBox(height: 4),
          StyledAmountText(
            amount: totalBalance,
            currencyCode: currencyCode,
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w900,
              color: theme.ink,
              letterSpacing: -1,
            ),
            decimalScale: 0.62,
          ),
          const SizedBox(height: 6),
          Text(
            '${accounts.length} account${accounts.length == 1 ? '' : 's'} · ${cards.length} card${cards.length == 1 ? '' : 's'}',
            style: TextStyle(fontSize: 12, color: theme.inkMuted, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 28),

          // ── Cards carousel ────────────────────────────────────────────
          SectionHeader(
            title: 'Cards',
            theme: theme,
            actionLabel: 'Add +',
            onAction: () => context.go('/cards'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 190,
            child: cards.isEmpty
                ? _EmptyCard(theme: theme)
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: cards.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, index) {
                      final card = cards[index];
                      return GestureDetector(
                        onTap: () {
                          Haptics.light();
                          context.go('/cards');
                        },
                        child: CardVisual(card: card),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 28),

          // ── Quick actions ─────────────────────────────────────────────
          SectionHeader(title: 'Quick Actions', theme: theme),
          const SizedBox(height: 12),
          GlassCard(
            theme: theme,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    _QuickAction(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Transfer',
                      theme: theme,
                      onTap: () => context.go('/transfer'),
                    ),
                    _QuickAction(
                      icon: Icons.phone_android_rounded,
                      label: 'Recharge',
                      theme: theme,
                      onTap: () => _openQuickPay(context, 'Mobile Recharge', Icons.phone_android_rounded, 'Bills & Utilities'),
                    ),
                    _QuickAction(
                      icon: Icons.live_tv_rounded,
                      label: 'TV Cable',
                      theme: theme,
                      onTap: () => _openQuickPay(context, 'TV Cable', Icons.live_tv_rounded, 'Bills & Utilities'),
                    ),
                    _QuickAction(
                      icon: Icons.bolt_rounded,
                      label: 'Electricity',
                      theme: theme,
                      onTap: () => _openQuickPay(context, 'Electricity', Icons.bolt_rounded, 'Bills & Utilities'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _QuickAction(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Accounts',
                      theme: theme,
                      onTap: () => _openAddAccount(context),
                    ),
                    _QuickAction(
                      icon: Icons.savings_rounded,
                      label: 'Savings',
                      theme: theme,
                      onTap: () => context.go('/more/deposits'),
                    ),
                    _QuickAction(
                      icon: Icons.receipt_long_rounded,
                      label: 'Invoices',
                      theme: theme,
                      onTap: () => context.go('/more/invoices'),
                    ),
                    _QuickAction(
                      icon: Icons.grid_view_rounded,
                      label: 'More',
                      theme: theme,
                      onTap: () => context.go('/more'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ── Recent transactions ───────────────────────────────────────
          SectionHeader(
            title: 'Last Transactions',
            theme: theme,
            actionLabel: 'View All ›',
            onAction: () => context.push('/home/transactions'),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'No transactions yet',
              subtitle: 'Your activity will appear here once you make your first transfer or payment.',
              theme: theme,
              actionLabel: 'Make a transfer',
              onAction: () => context.go('/transfer'),
            )
          else
            GlassCard(
              theme: theme,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    TransactionTile(
                      transaction: recent[i],
                      theme: theme,
                      currencyCode: currencyCode,
                      onTap: () => context.push('/receipt/${recent[i].id}'),
                    ),
                    if (i < recent.length - 1)
                      Divider(height: 1, color: theme.border),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _openQuickPay(BuildContext context, String title, IconData icon, String category) {
    Haptics.light();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickPaySheet(title: title, icon: icon, category: category),
    );
  }

  void _openAddAccount(BuildContext context) {
    Haptics.light();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddAccountSheet(),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VaultaTheme theme;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: theme.isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : theme.ink.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: theme.border),
              ),
              child: Icon(icon, size: 24, color: theme.ink),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final VaultaTheme theme;

  const _EmptyCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: theme.border, width: 1.5),
        color: theme.card.withValues(alpha: 0.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.credit_card_rounded, size: 36, color: theme.inkFaint),
          const SizedBox(height: 10),
          Text(
            'No cards yet',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.ink),
          ),
          const SizedBox(height: 4),
          Text(
            'Open an account to get your virtual card.',
            style: TextStyle(fontSize: 12, color: theme.inkMuted),
          ),
        ],
      ),
    );
  }
}

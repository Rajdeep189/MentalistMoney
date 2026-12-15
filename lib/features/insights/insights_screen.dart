import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';

/// Insights tab: total spending, a stacked category arc, per-category
/// cards with trend arrows, and a 7-day expense overview.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  String _period = 'Weekly';

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;
    final transactions = ref.watch(transactionsProvider);

    final now = DateTime.now();
    final rangeStart = switch (_period) {
      'Weekly' => now.subtract(const Duration(days: 7)),
      'Monthly' => DateTime(now.year, now.month - 1, now.day),
      _ => DateTime(now.year - 10, now.month, now.day),
    };

    final debits = transactions
        .where((t) => !t.isCredit && t.timestamp.isAfter(rangeStart))
        .toList();
    final credits = transactions
        .where((t) => t.isCredit && t.timestamp.isAfter(rangeStart))
        .toList();

    final totalSpending = debits.fold<double>(0, (sum, t) => sum + t.amount);
    final totalIncome = credits.fold<double>(0, (sum, t) => sum + t.amount);

    // Group by category.
    final byCategory = <String, double>{};
    for (final t in debits) {
      byCategory[t.category] = (byCategory[t.category] ?? 0) + t.amount;
    }
    final categories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Daily spend for the last 7 days (expense overview rings).
    final daily = List<double>.filled(7, 0);
    for (final t in debits) {
      final daysAgo = now.difference(t.timestamp).inDays;
      if (daysAgo >= 0 && daysAgo < 7) {
        daily[6 - daysAgo] += t.amount;
      }
    }
    final maxDaily = daily.fold<double>(0.01, (m, v) => math.max(m, v));

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Insights',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: theme.ink,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              _PeriodDropdown(
                period: _period,
                theme: theme,
                onChanged: (value) {
                  Haptics.selection();
                  setState(() => _period = value);
                },
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Total spending card
          GlassCard(
            theme: theme,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Spending',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: theme.inkMuted),
                      ),
                      const SizedBox(height: 6),
                      StyledAmountText(
                        amount: totalSpending,
                        currencyCode: currencyCode,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: theme.ink,
                          letterSpacing: -0.8,
                        ),
                        decimalScale: 0.62,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Income: ${CurrencyFormatter.format(totalIncome, currencyCode)}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: theme.success),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.card,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: theme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.public_rounded, size: 15, color: theme.inkMuted),
                      const SizedBox(width: 5),
                      Text(
                        'All',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (debits.isEmpty)
            EmptyState(
              icon: Icons.insights_rounded,
              title: 'No spending to analyze',
              subtitle: 'Once you start making payments, your spending patterns will show up here.',
              theme: theme,
              actionLabel: 'Make a transfer',
              onAction: () => context.go('/transfer'),
            )
          else ...[
            // Category arc + legend
            GlassCard(
              theme: theme,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    height: 170,
                    child: CustomPaint(
                      size: const Size(double.infinity, 170),
                      painter: _ArcPainter(
                        values: [for (final c in categories.take(4)) c.value],
                        colors: [
                          theme.accent,
                          const Color(0xFFF59E0B),
                          const Color(0xFF22C55E),
                          const Color(0xFFE879F9),
                        ],
                        trackColor: theme.border,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final entry in categories.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: [
                                theme.accent,
                                const Color(0xFFF59E0B),
                                const Color(0xFF22C55E),
                                const Color(0xFFE879F9),
                              ][categories.indexOf(entry) % 4],
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.key,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.ink),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(entry.value, currencyCode),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: theme.ink,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Category stat cards (2-column grid, like the reference)
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.7,
              children: [
                for (final entry in categories.take(4))
                  _CategoryStatCard(
                    theme: theme,
                    category: entry.key,
                    amount: entry.value,
                    currencyCode: currencyCode,
                    total: totalSpending,
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Expense overview — 7 day rings
            GlassCard(
              theme: theme,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Expense Overview',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: theme.ink),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: theme.inkFaint, size: 22),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < 7; i++)
                        _DayRing(
                          theme: theme,
                          dayLabel: _dayLabel(i),
                          progress: (daily[i] / maxDaily).clamp(0.05, 1.0),
                          isToday: i == 6,
                          amount: daily[i],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Avg ${CurrencyFormatter.format(totalSpending / 7, currencyCode)} / day',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: theme.inkMuted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _dayLabel(int index) {
    const labels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final now = DateTime.now();
    final day = now.subtract(Duration(days: 6 - index)).weekday % 7;
    return labels[day];
  }
}

class _PeriodDropdown extends StatelessWidget {
  final String period;
  final VaultaTheme theme;
  final ValueChanged<String> onChanged;

  const _PeriodDropdown({
    required this.period,
    required this.theme,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: period,
          isDense: true,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.ink),
          dropdownColor: theme.card,
          items: const [
            DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
            DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
            DropdownMenuItem(value: 'All Time', child: Text('All Time')),
          ],
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _CategoryStatCard extends StatelessWidget {
  final VaultaTheme theme;
  final String category;
  final double amount;
  final String currencyCode;
  final double total;

  const _CategoryStatCard({
    required this.theme,
    required this.category,
    required this.amount,
    required this.currencyCode,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final percent = total > 0 ? (amount / total * 100) : 0.0;
    return GlassCard(
      theme: theme,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            category,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.accent),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(amount, currencyCode),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: theme.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '${percent.toStringAsFixed(0)}% of spending',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _DayRing extends StatelessWidget {
  final VaultaTheme theme;
  final String dayLabel;
  final double progress;
  final bool isToday;
  final double amount;

  const _DayRing({
    required this.theme,
    required this.dayLabel,
    required this.progress,
    required this.isToday,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomPaint(
          size: const Size(34, 34),
          painter: _SmallRingPainter(
            progress: progress,
            trackColor: theme.border,
            progressColor: theme.accent,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isToday ? theme.ink : Colors.transparent,
          ),
          child: Center(
            child: Text(
              dayLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: isToday ? theme.onCta : theme.inkMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArcPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final Color trackColor;

  _ArcPainter({
    required this.values,
    required this.colors,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, v) => sum + v);
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height);
    final maxRadius = size.width * 0.42;

    // Semi-circular stacked arcs (each category a band), like the reference.
    for (var i = 0; i < values.length; i++) {
      final radius = maxRadius - i * 18.0;
      if (radius <= 10) break;
      final sweep = math.pi * (values[i] / total);
      final start = math.pi + (math.pi - sweep) / 2;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..color = colors[i % colors.length];

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.colors != colors;
  }
}

class _SmallRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _SmallRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.5;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = trackColor,
    );

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = progressColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SmallRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.progressColor != progressColor;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../models/match.dart';
import '../../providers/matches_provider.dart';
import 'calendar_sheet.dart';

/// Slides a detail panel in from the right ("branch linking").
Future<void> slideToPanel(BuildContext context, Widget panel) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
      pageBuilder: (context, animation, secondaryAnimation) => panel,
    ),
  );
}

/// The three insight tiles under the hero card (Runs / Wickets / Matches).
class InsightTiles extends ConsumerWidget {
  const InsightTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final date = ref.watch(homeDateProvider);
    final data = ref.watch(matchesProvider);

    final matches = date == null ? data.matches : data.matchesOn(date);
    int runs = 0, wickets = 0;
    for (final match in matches) {
      final summary = data.summaryOf(match);
      runs += summary.totalRuns;
      wickets += summary.totalWickets;
    }

    return Row(
      children: [
        Expanded(
          child: _StatTile(
            color: const Color(0xFF16A34A),
            icon: Icons.sports_cricket_rounded,
            label: 'Runs',
            value: '$runs',
            foot: date == null ? 'all time' : Fmt.dateShort(date),
            onTap: () => slideToPanel(
                context, _InsightPanel(kind: _PanelKind.runs, date: date)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            color: const Color(0xFFEF4444),
            icon: Icons.dangerous_rounded,
            label: 'Wickets',
            value: '$wickets',
            foot: date == null ? 'all time' : Fmt.dateShort(date),
            onTap: () => slideToPanel(
                context, _InsightPanel(kind: _PanelKind.wickets, date: date)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            color: scheme.onSurfaceVariant,
            icon: Icons.emoji_events_outlined,
            label: 'Matches',
            value: '${matches.length}',
            foot: date == null ? 'played' : 'that day',
            onTap: () => slideToPanel(
                context, _InsightPanel(kind: _PanelKind.matches, date: date)),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final String value;
  final String foot;
  final VoidCallback onTap;

  const _StatTile({
    required this.color,
    required this.icon,
    required this.label,
    required this.value,
    required this.foot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        Haptics.light();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 17, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              foot,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PanelKind { runs, wickets, matches }

/// Detail panel for one tile — card list sorted per the tile's metric.
class _InsightPanel extends ConsumerWidget {
  final _PanelKind kind;
  final DateTime? date;

  const _InsightPanel({required this.kind, this.date});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(matchesProvider);
    final day = date;
    var matches = day == null ? data.matches : data.matchesOn(day);

    final title = switch (kind) {
      _PanelKind.runs => 'Top scoring matches',
      _PanelKind.wickets => 'Matches with most wickets',
      _PanelKind.matches => day == null ? 'All matches' : 'Matches on ${Fmt.dateShort(day)}',
    };

    if (kind == _PanelKind.runs) {
      matches = [...matches]
        ..sort((a, b) =>
            data.summaryOf(b).totalRuns.compareTo(data.summaryOf(a).totalRuns));
    } else if (kind == _PanelKind.wickets) {
      matches = [...matches]
        ..sort((a, b) => data
            .summaryOf(b)
            .totalWickets
            .compareTo(data.summaryOf(a).totalWickets));
    } else {
      matches = [...matches]
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: matches.isEmpty
          ? const EmptyState(
              icon: Icons.hourglass_empty_rounded,
              title: 'Nothing here yet',
              subtitle: 'Play a few matches and this panel fills up automatically.',
            )
          : ListView.separated(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: matches.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final match = matches[index];
                final summary = data.summaryOf(match);
                final maxRuns = matches
                    .map((m) => data.summaryOf(m).totalRuns)
                    .fold<int>(1, (a, b) => a > b ? a : b);
                final value = switch (kind) {
                  _PanelKind.runs => summary.totalRuns,
                  _PanelKind.wickets => summary.totalWickets,
                  _PanelKind.matches => summary.totalRuns,
                };
                final denom = kind == _PanelKind.wickets
                    ? matches
                        .map((m) => data.summaryOf(m).totalWickets)
                        .fold<int>(1, (a, b) => a > b ? a : b)
                    : maxRuns;

                return AppCard(
                  animate: false,
                  onTap: () {
                    Haptics.light();
                    context.push('/match/${match.id}');
                  },
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              Fmt.dateShort(match.scheduledAt),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              summary.scoreLine,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '$value',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: SizedBox(
                          height: 8,
                          child: Stack(
                            children: [
                              Container(color: scheme.surfaceContainerHighest),
                              FractionallySizedBox(
                                widthFactor: denom == 0 ? 0 : value / denom,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: kind == _PanelKind.wickets
                                        ? const Color(0xFFEF4444)
                                        : scheme.primary,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (match.resultSummary.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          match.resultSummary,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}

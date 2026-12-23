import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/app_card.dart';
import '../../models/match.dart';
import '../../providers/matches_provider.dart';
import '../../providers/players_provider.dart';
import '../../providers/teams_provider.dart';
import 'calendar_sheet.dart';

/// Overview section: Teams, Top bat, Top ball and Analytics cards with
/// expandable "more" content (the round chevron in the card corner).
class OverviewSection extends ConsumerWidget {
  const OverviewSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: const [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _TopBatCard()),
            SizedBox(width: 12),
            Expanded(child: _TopBallCard()),
          ],
        ),
        SizedBox(height: 12),
        _TeamsCard(),
        SizedBox(height: 12),
        _AnalyticsCard(),
      ],
    );
  }
}

/// Round corner control: chevron reveals more rows.
class _ExpandButton extends StatelessWidget {
  final bool expanded;
  final VoidCallback onTap;

  const _ExpandButton({required this.expanded, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        Haptics.selection();
        onTap();
      },
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          expanded
              ? Icons.keyboard_arrow_up_rounded
              : Icons.keyboard_arrow_down_rounded,
          size: 19,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

class _TopBatCard extends ConsumerStatefulWidget {
  const _TopBatCard();

  @override
  ConsumerState<_TopBatCard> createState() => _TopBatCardState();
}

class _TopBatCardState extends ConsumerState<_TopBatCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.sports_cricket_rounded,
                    size: 18, color: Color(0xFF16A34A)),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Top bat',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              _ExpandButton(
                expanded: _expanded,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<BattingStats>>(
            future: StatsEngine.topBatters(limit: 6),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? const <BattingStats>[];
              if (stats.isEmpty) {
                return Text(
                  'No batting data yet',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }
              final rows = _expanded ? stats : stats.take(3).toList();
              return Column(
                children: [
                  for (final row in rows)
                    _LeaderRow(
                      playerId: row.playerId,
                      left: '${row.runs} runs',
                      right: 'SR ${row.strikeRate.toStringAsFixed(0)}',
                      color: const Color(0xFF16A34A),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TopBallCard extends ConsumerStatefulWidget {
  const _TopBallCard();

  @override
  ConsumerState<_TopBallCard> createState() => _TopBallCardState();
}

class _TopBallCardState extends ConsumerState<_TopBallCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.sports_baseball_rounded,
                    size: 18, color: Color(0xFF3B82F6)),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Top ball',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              _ExpandButton(
                expanded: _expanded,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<BowlingStats>>(
            future: StatsEngine.topBowlers(limit: 6),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? const <BowlingStats>[];
              if (stats.isEmpty) {
                return Text(
                  'No bowling data yet',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }
              final rows = _expanded ? stats : stats.take(3).toList();
              return Column(
                children: [
                  for (final row in rows)
                    _LeaderRow(
                      playerId: row.playerId,
                      left: '${row.wickets} wkts',
                      right: 'Eco ${row.economy.toStringAsFixed(1)}',
                      color: const Color(0xFF3B82F6),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LeaderRow extends ConsumerWidget {
  final int playerId;
  final String left;
  final String right;
  final Color color;

  const _LeaderRow({
    required this.playerId,
    required this.left,
    required this.right,
    required this.color,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final player = ref.watch(playerByIdProvider(playerId));
    return GestureDetector(
      onTap: () {
        Haptics.light();
        context.push('/player/$playerId');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: color.withValues(alpha: 0.2),
              child: Text(
                player?.initials ?? '?',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                player?.name ?? 'Player',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  left,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  right,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamsCard extends ConsumerWidget {
  const _TeamsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final teams = ref.watch(teamsProvider);
    final data = ref.watch(matchesProvider);

    return AppCard(
      onTap: () {
        Haptics.light();
        context.go('/teams');
      },
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.groups_rounded,
                    size: 19, color: scheme.primary),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Teams',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${teams.length} teams',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: scheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 14),
          if (teams.isEmpty)
            Text(
              'Add your teams to start scoring.',
              style: TextStyle(
                  fontSize: 12.5, color: scheme.onSurfaceVariant),
            )
          else ...[
            SizedBox(
              height: 44,
              child: Stack(
                children: [
                  for (var i = 0; i < teams.length && i < 5; i++)
                    Positioned(
                      left: i * 32.0,
                      child: Tooltip(
                        message: teams[i].name,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: teams[i].teamColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: scheme.surfaceContainer, width: 2.5),
                          ),
                          child: Center(
                            child: Text(
                              teams[i].initials,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (teams.length > 5)
                    Positioned(
                      left: 5 * 32.0,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: scheme.surfaceContainer, width: 2.5),
                        ),
                        child: Center(
                          child: Text(
                            '+${teams.length - 5}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final team in teams.take(4))
                  Builder(builder: (context) {
                    final record = data.recordFor(team.id ?? 0);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${team.shortCode} · ${record.won}W ${record.lost}L',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Rich, colorized analytics with match-wise and date-wise bars.
class _AnalyticsCard extends ConsumerStatefulWidget {
  const _AnalyticsCard();

  @override
  ConsumerState<_AnalyticsCard> createState() => _AnalyticsCardState();
}

class _AnalyticsCardState extends ConsumerState<_AnalyticsCard> {
  bool _expanded = false;
  bool _dateWise = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(matchesProvider);
    final teams = ref.watch(teamsProvider);
    final dateFilter = ref.watch(homeDateProvider);

    final matches = (dateFilter == null
            ? data.matches
            : data.matchesOn(dateFilter))
        .take(_expanded ? 20 : 6)
        .toList();

    // Group by date when in date-wise mode.
    final bars = <_BarDatum>[];
    if (_dateWise) {
      final perDay = <DateTime, int>{};
      for (final match in data.matches) {
        final day = DateTime(match.scheduledAt.year, match.scheduledAt.month,
            match.scheduledAt.day);
        perDay[day] = (perDay[day] ?? 0) + data.summaryOf(match).totalRuns;
      }
      final days = perDay.keys.toList()..sort();
      for (final day in days.take(_expanded ? 14 : 7)) {
        bars.add(_BarDatum(
          label: '${day.day}',
          values: [perDay[day] ?? 0],
          colors: [scheme.primary],
          caption: Fmt.dateShort(day),
        ));
      }
    } else {
      for (final match in matches) {
        final summary = data.summaryOf(match);
        final values = <int>[];
        final colors = <Color>[];
        for (final innings in summary.innings) {
          final team = teams.where((t) => t.id == innings.battingTeamId).toList();
          values.add(innings.runs);
          colors.add(team.isEmpty ? scheme.primary : team.first.teamColor);
        }
        bars.add(_BarDatum(
          label: '#${match.id}',
          values: values,
          colors: colors,
          caption: Fmt.dateShort(match.scheduledAt),
        ));
      }
    }

    final maxValue = bars
        .expand((bar) => bar.values)
        .fold<int>(1, (a, b) => a > b ? a : b);

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bar_chart_rounded,
                    size: 19, color: Color(0xFF8B5CF6)),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Analytics',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
              ),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Match')),
                  ButtonSegment(value: 1, label: Text('Date')),
                ],
                selected: {_dateWise ? 1 : 0},
                onSelectionChanged: (selection) {
                  Haptics.selection();
                  setState(() => _dateWise = selection.first == 1);
                },
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 6),
              _ExpandButton(
                expanded: _expanded,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (bars.isEmpty)
            Text(
              'Analytics unlock after your first match.',
              style: TextStyle(
                  fontSize: 12.5, color: scheme.onSurfaceVariant),
            )
          else
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final bar in bars)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            for (var i = bar.values.length - 1; i >= 0; i--)
                              Container(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 1.5),
                                height: 100 *
                                    (bar.values[i] / maxValue)
                                        .clamp(0.04, 1.0),
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: bar.colors[i]
                                      .withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                              ),
                            const SizedBox(height: 6),
                            Text(
                              bar.label,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (_expanded && bars.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                for (final bar in bars)
                  Text(
                    '${bar.label} ${bar.caption} — ${bar.values.join('/')}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BarDatum {
  final String label;
  final List<int> values;
  final List<Color> colors;
  final String caption;

  const _BarDatum({
    required this.label,
    required this.values,
    required this.colors,
    required this.caption,
  });
}

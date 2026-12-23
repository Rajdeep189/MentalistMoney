import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/common.dart';
import '../../providers/matches_provider.dart';
import '../../providers/players_provider.dart';
import '../../providers/teams_provider.dart';

/// Stats tab: leaderboards, best performances, team standings and
/// per-date run charts — colorized and grouped for a quick first look.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _tab = 0; // 0 = Batting, 1 = Bowling, 2 = Teams

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const HomeTopBar(title: 'Stats'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: SegmentedOptions<int>(
              options: const [
                (value: 0, label: 'Batting', icon: Icons.sports_cricket_rounded),
                (value: 1, label: 'Bowling', icon: Icons.sports_baseball_rounded),
                (value: 2, label: 'Teams', icon: Icons.groups_rounded),
              ],
              selected: _tab,
              onSelected: (value) {
                Haptics.selection();
                setState(() => _tab = value);
              },
            ),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
              children: [
                if (_tab == 0) const _BattingView(),
                if (_tab == 1) const _BowlingView(),
                if (_tab == 2) const _TeamsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BattingView extends ConsumerStatefulWidget {
  const _BattingView();

  @override
  ConsumerState<_BattingView> createState() => _BattingViewState();
}

class _BattingViewState extends ConsumerState<_BattingView> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<List<BattingGame>>(
          future: StatsEngine.bestScores(limit: 5),
          builder: (context, snapshot) {
            final games = snapshot.data ?? const <BattingGame>[];
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          color: Color(0xFFF59E0B), size: 22),
                      const SizedBox(width: 8),
                      const Text('Best scores',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (games.isEmpty)
                    Text(
                      'Play some matches to unlock highlights.',
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.onSurfaceVariant),
                    )
                  else
                    for (final game in games)
                      _PlayerLine(
                        playerId: game.playerId,
                        trailing:
                            '${game.runs}${game.notOut ? '*' : ''} (${game.balls})',
                        color: const Color(0xFFF59E0B),
                      ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<BattingStats>>(
          future: StatsEngine.topBatters(limit: _showAll ? 100 : 8),
          builder: (context, snapshot) {
            final stats = snapshot.data ?? const <BattingStats>[];
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Career batting',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      if (stats.length > 8)
                        TextButton(
                          onPressed: () {
                            Haptics.light();
                            setState(() => _showAll = !_showAll);
                          },
                          child: Text(_showAll ? 'Show less' : 'Show all'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const _HeaderRow(cells: ['Player', 'Runs', 'Avg', 'SR', 'HS']),
                  for (final row in stats)
                    _PlayerLine(
                      playerId: row.playerId,
                      trailing:
                          '${row.runs}   ${row.average.toStringAsFixed(1)}   '
                          '${row.strikeRate.toStringAsFixed(1)}   ${row.highScoreStr}',
                      color: const Color(0xFF16A34A),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _BowlingView extends ConsumerStatefulWidget {
  const _BowlingView();

  @override
  ConsumerState<_BowlingView> createState() => _BowlingViewState();
}

class _BowlingViewState extends ConsumerState<_BowlingView> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<List<BowlingGame>>(
          future: StatsEngine.bestSpells(limit: 5),
          builder: (context, snapshot) {
            final games = snapshot.data ?? const <BowlingGame>[];
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bolt_rounded,
                          color: Color(0xFF3B82F6), size: 22),
                      const SizedBox(width: 8),
                      const Text('Best spells',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (games.isEmpty)
                    Text(
                      'Bowling highlights unlock after some matches.',
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.onSurfaceVariant),
                    )
                  else
                    for (final game in games)
                      _PlayerLine(
                        playerId: game.playerId,
                        trailing:
                            '${game.figure} (${Fmt.overs(game.balls)} ov)',
                        color: const Color(0xFF3B82F6),
                      ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<BowlingStats>>(
          future: StatsEngine.topBowlers(limit: _showAll ? 100 : 8),
          builder: (context, snapshot) {
            final stats = snapshot.data ?? const <BowlingStats>[];
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Career bowling',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      if (stats.length > 8)
                        TextButton(
                          onPressed: () {
                            Haptics.light();
                            setState(() => _showAll = !_showAll);
                          },
                          child: Text(_showAll ? 'Show less' : 'Show all'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const _HeaderRow(
                      cells: ['Player', 'Wkts', 'Econ', 'Avg', 'Balls']),
                  for (final row in stats)
                    _PlayerLine(
                      playerId: row.playerId,
                      trailing:
                          '${row.wickets}   ${row.economy.toStringAsFixed(2)}   '
                          '${row.average.toStringAsFixed(1)}   ${Fmt.overs(row.balls)}',
                      color: const Color(0xFF3B82F6),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TeamsView extends ConsumerWidget {
  const _TeamsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(teamsProvider);
    final data = ref.watch(matchesProvider);
    final scheme = Theme.of(context).colorScheme;

    if (teams.isEmpty) {
      return const EmptyState(
        icon: Icons.groups_outlined,
        title: 'No teams yet',
        subtitle: 'Create teams to see standings here.',
      );
    }

    // Rank by wins.
    final ranked = [...teams]
      ..sort((a, b) {
        final ra = data.recordFor(a.id ?? 0);
        final rb = data.recordFor(b.id ?? 0);
        return rb.won.compareTo(ra.won);
      });

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Team standings',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          for (final team in ranked)
            Builder(builder: (context) {
              final record = data.recordFor(team.id ?? 0);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: team.teamColor,
                      child: Text(
                        team.initials,
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        team.name,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${record.played}P · ${record.won}W · ${record.lost}L',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  final List<String> cells;

  const _HeaderRow({required this.cells});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        cells.join('        '),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: scheme.onSurfaceVariant,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _PlayerLine extends ConsumerWidget {
  final int playerId;
  final String trailing;
  final Color color;

  const _PlayerLine({
    required this.playerId,
    required this.trailing,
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
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: color.withValues(alpha: 0.18),
              child: Text(
                player?.initials ?? '?',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: color),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                player?.name ?? 'Player',
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              trailing,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

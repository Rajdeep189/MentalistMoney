import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/db_helper.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../models/match.dart';
import '../../models/player.dart';
import '../../providers/matches_provider.dart';
import '../../providers/teams_provider.dart';

/// Match summary + full batting & bowling scorecards per innings.
class MatchDetailScreen extends ConsumerWidget {
  final int matchId;

  const MatchDetailScreen({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(matchesProvider);
    final teams = ref.watch(teamsProvider);

    final matches = data.matches.where((m) => m.id == matchId).toList();
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Match')),
        body: const EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Match not found',
          subtitle: 'It may have been deleted.',
        ),
      );
    }
    final match = matches.first;
    final summary = data.summaryOf(match);

    String teamName(int id) {
      final found = teams.where((t) => t.id == id).toList();
      return found.isEmpty ? 'Team' : found.first.name;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Match #${match.id}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              Haptics.light();
              Share.share(
                'Match #${match.id}\n${summary.scoreLine}\n${match.resultSummary}',
              );
            },
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: match.status == MatchStatus.live
                            ? scheme.error
                            : scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        match.status.label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: match.status == MatchStatus.live
                              ? Colors.white
                              : scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        Fmt.date(match.scheduledAt),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final innings in summary.innings) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          teamName(innings.battingTeamId),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${innings.runs}/${innings.wickets}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '(${Fmt.overs(innings.legalBalls)})',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                if (match.resultSummary.isNotEmpty) ...[
                  Divider(color: scheme.outlineVariant),
                  Text(
                    match.resultSummary,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ],
                if (match.tossWinnerTeamId != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${teamName(match.tossWinnerTeamId!)} won the toss and chose to ${match.tossDecision?.label ?? 'bat'}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final innings in summary.innings) ...[
            _InningsScorecard(match: match, innings: innings),
            const SizedBox(height: 12),
          ],
          if (match.status == MatchStatus.live)
            FilledButton.icon(
              onPressed: () {
                Haptics.medium();
                context.go('/scoring');
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Resume scoring'),
            ),
        ],
      ),
    );
  }
}

class _InningsScorecard extends StatelessWidget {
  final MatchModel match;
  final InningsSummary innings;

  const _InningsScorecard({required this.match, required this.innings});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Innings ${innings.inningsNo}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          FutureBuilder<_InningsData>(
            future: _loadInnings(innings.inningsId),
            builder: (context, snapshot) {
              final dataSnap = snapshot.data;
              final balls = dataSnap?.balls ?? const <BallEvent>[];
              final names = dataSnap?.names ?? const <int, String>{};
              if (balls.isEmpty) {
                return Text(
                  'No deliveries recorded.',
                  style: TextStyle(
                      fontSize: 12.5, color: scheme.onSurfaceVariant),
                );
              }
              final batting = _battingTable(balls, names);
              final bowling = _bowlingTable(balls, names);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TableHeader(
                      labels: const ['Batter', 'R', 'B', '4s', '6s', 'SR']),
                  for (final row in batting)
                    _ScoreRow(cells: [
                      row.name,
                      '${row.runs}${row.notOut ? '*' : ''}',
                      '${row.balls}',
                      '${row.fours}',
                      '${row.sixes}',
                      Fmt.strikeRateStr(row.runs, row.balls),
                    ]),
                  Divider(color: scheme.outlineVariant, height: 20),
                  _TableHeader(
                      labels: const ['Bowler', 'O', 'R', 'W', 'Econ']),
                  for (final row in bowling)
                    _ScoreRow(cells: [
                      row.name,
                      Fmt.overs(row.balls),
                      '${row.runsConceded}',
                      '${row.wickets}',
                      Fmt.economyStr(row.runsConceded, row.balls),
                    ]),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<_InningsData> _loadInnings(int inningsId) async {
    final balls = await DbHelper.instance.getBalls(inningsId);
    final players = await DbHelper.instance.getPlayers();
    final names = <int, String>{
      for (final player in players)
        if (player.id != null) player.id!: player.name,
    };
    return _InningsData(balls, names);
  }

  List<_BatRow> _battingTable(
      List<BallEvent> balls, Map<int, String> names) {
    final byPlayer = <int, _BatRow>{};
    for (final ball in balls) {
      if (ball.strikerId == 0) continue;
      final row = byPlayer.putIfAbsent(
          ball.strikerId,
          () => _BatRow(
              name: names[ball.strikerId] ?? 'Player ${ball.strikerId}'));
      row.runs += ball.runsBat;
      if (ball.isLegal) row.balls++;
      if (ball.runsBat == 4) row.fours++;
      if (ball.runsBat == 6) row.sixes++;
      if (ball.wicketType != null && ball.playerOutId == ball.strikerId) {
        row.out = true;
      }
    }
    return byPlayer.values.toList()
      ..sort((a, b) => b.runs.compareTo(a.runs));
  }

  List<_BowlRow> _bowlingTable(
      List<BallEvent> balls, Map<int, String> names) {
    final byPlayer = <int, _BowlRow>{};
    for (final ball in balls) {
      if (ball.bowlerId == 0) continue;
      final row = byPlayer.putIfAbsent(
          ball.bowlerId,
          () => _BowlRow(
              name: names[ball.bowlerId] ?? 'Player ${ball.bowlerId}'));
      if (ball.isLegal) row.balls++;
      row.runsConceded += ball.runsConceded;
      if (ball.wicketType != null && ball.wicketType!.creditedToBowler) {
        row.wickets++;
      }
    }
    return byPlayer.values.toList()
      ..sort((a, b) => b.wickets.compareTo(a.wickets));
  }
}

class _InningsData {
  final List<BallEvent> balls;
  final Map<int, String> names;

  const _InningsData(this.balls, this.names);
}

class _BatRow {
  final String name;
  int runs = 0;
  int balls = 0;
  int fours = 0;
  int sixes = 0;
  bool out = false;

  _BatRow({required this.name});

  bool get notOut => !out;
}

class _BowlRow {
  final String name;
  int balls = 0;
  int runsConceded = 0;
  int wickets = 0;

  _BowlRow({required this.name});
}

class _TableHeader extends StatelessWidget {
  final List<String> labels;

  const _TableHeader({required this.labels});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              labels.first,
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurfaceVariant),
            ),
          ),
          for (final label in labels.skip(1))
            Expanded(
              flex: 1,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final List<String> cells;

  const _ScoreRow({required this.cells});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              cells.first,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (final cell in cells.skip(1))
            Expanded(
              flex: 1,
              child: Text(
                cell,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

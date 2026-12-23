import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../models/match.dart';
import '../../models/player.dart';
import '../../providers/matches_provider.dart';
import '../../providers/players_provider.dart';
import '../../providers/teams_provider.dart';

/// Player profile: career batting & bowling cards plus a match log.
class PlayerDetailScreen extends ConsumerWidget {
  final int playerId;

  const PlayerDetailScreen({super.key, required this.playerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final player = ref.watch(playerByIdProvider(playerId));
    final teams = ref.watch(teamsProvider);
    final data = ref.watch(matchesProvider);

    if (player == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Player')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Player not found',
          subtitle: 'They may have been removed.',
        ),
      );
    }

    final team = teams.where((t) => t.id == player.teamId).toList();

    return Scaffold(
      appBar: AppBar(title: Text(player.name)),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: (team.isEmpty
                          ? scheme.primary
                          : team.first.teamColor)
                      .withValues(alpha: 0.22),
                  child: Text(
                    player.initials,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: team.isEmpty ? scheme.primary : team.first.teamColor,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(player.name,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        '${player.role.label} · ${team.isEmpty ? '' : team.first.name}'
                        '${player.jersey > 0 ? ' · #${player.jersey}' : ''}',
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<(BattingStats?, BowlingStats?)>(
            future: _career(playerId),
            builder: (context, snapshot) {
              final career = snapshot.data;
              final batting = career?.$1;
              final bowling = career?.$2;
              return Column(
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Batting',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _StatBox(
                                label: 'Runs',
                                value: '${batting?.runs ?? 0}'),
                            _StatBox(
                                label: 'Avg',
                                value: (batting?.average ?? 0)
                                    .toStringAsFixed(1)),
                            _StatBox(
                                label: 'SR',
                                value: (batting?.strikeRate ?? 0)
                                    .toStringAsFixed(1)),
                            _StatBox(
                                label: 'HS',
                                value: batting?.highScoreStr ?? '0'),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _StatBox(
                                label: 'Innings',
                                value: '${batting?.innings ?? 0}'),
                            _StatBox(
                                label: '4s',
                                value: '${batting?.fours ?? 0}'),
                            _StatBox(
                                label: '6s',
                                value: '${batting?.sixes ?? 0}'),
                            _StatBox(
                                label: 'Balls',
                                value: '${batting?.balls ?? 0}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Bowling',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _StatBox(
                                label: 'Wickets',
                                value: '${bowling?.wickets ?? 0}'),
                            _StatBox(
                                label: 'Econ',
                                value: (bowling?.economy ?? 0)
                                    .toStringAsFixed(2)),
                            _StatBox(
                                label: 'Avg',
                                value: (bowling?.average ?? 0)
                                    .toStringAsFixed(1)),
                            _StatBox(
                                label: 'Balls',
                                value: '${bowling?.balls ?? 0}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SectionHeader(title: 'Match log'),
          Builder(builder: (context) {
            final played = data.matches
                .where((match) => match.status == MatchStatus.finished)
                .take(10)
                .toList();
            if (played.isEmpty) {
              return Text(
                'Match history appears here once you score games.',
                style:
                    TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
              );
            }
            return Column(
              children: [
                for (final match in played)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      animate: false,
                      padding: const EdgeInsets.all(13),
                      onTap: () {
                        Haptics.light();
                        context.push('/match/${match.id}');
                      },
                      child: Row(
                        children: [
                          const Icon(Icons.sports_cricket_rounded, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Match #${match.id} · ${Fmt.dateShort(match.scheduledAt)}',
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            match.resultSummary,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Future<(BattingStats?, BowlingStats?)> _career(int playerId) async {
    final batters = await StatsEngine.topBatters(limit: 500);
    final bowlers = await StatsEngine.topBowlers(limit: 500);
    BattingStats? batting;
    BowlingStats? bowling;
    for (final row in batters) {
      if (row.playerId == playerId) batting = row;
    }
    for (final row in bowlers) {
      if (row.playerId == playerId) bowling = row;
    }
    return (batting, bowling);
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

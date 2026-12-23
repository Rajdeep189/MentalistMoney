import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../models/match.dart';
import '../../models/player.dart';
import '../../providers/matches_provider.dart';
import '../../providers/players_provider.dart';
import '../../providers/scoring_provider.dart';
import '../../providers/teams_provider.dart';

/// Live ball-by-ball scorer.
class ScoringScreen extends ConsumerStatefulWidget {
  const ScoringScreen({super.key});

  @override
  ConsumerState<ScoringScreen> createState() => _ScoringScreenState();
}

class _ScoringScreenState extends ConsumerState<ScoringScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeResume();
    });
  }

  Future<void> _maybeResume() async {
    final scoring = ref.read(scoringProvider);
    if (scoring.hasMatch) return;
    final live = ref.read(matchesProvider).liveMatch;
    if (live != null) {
      await ref.read(scoringProvider.notifier).resumeMatch(live);
    } else if (mounted) {
      context.go('/home');
    }
  }

  // ── Sheets ──────────────────────────────────────────────────────────

  void _pickOpening() {
    _pickBatters(opening: true);
  }

  void _pickBatters({bool opening = false}) {
    final scoring = ref.read(scoringProvider);
    final players =
        ref.read(teamPlayersProvider(scoring.battingTeamId));
    if (players.isEmpty) return;

    int? first;
    int? second;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    opening ? 'Opening batters' : 'Next batter',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.5,
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final player in players)
                          ListTile(
                            onTap: () {
                              Haptics.selection();
                              setSheetState(() {
                                if (opening && first == null) {
                                  first = player.id;
                                } else if (opening) {
                                  second = player.id;
                                } else {
                                  Navigator.of(sheetContext).pop();
                                  ref
                                      .read(scoringProvider.notifier)
                                      .setNextBatter(player.id!);
                                }
                              });
                              if (opening && first != null && second != null) {
                                Navigator.of(sheetContext).pop();
                                ref.read(scoringProvider.notifier).setBatters(
                                      strikerId: first!,
                                      nonStrikerId: second!,
                                    );
                              }
                            },
                            leading: CircleAvatar(
                              radius: 16,
                              child: Text(player.initials,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800)),
                            ),
                            title: Text(player.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(player.role.label,
                                style: const TextStyle(fontSize: 11.5)),
                            trailing: opening
                                ? Text(
                                    first == player.id
                                        ? 'Striker'
                                        : second == player.id
                                            ? 'Non-striker'
                                            : '',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary),
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _pickBowler() {
    final scoring = ref.read(scoringProvider);
    final players =
        ref.read(teamPlayersProvider(scoring.bowlingTeamId));
    if (players.isEmpty) return;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const Text('Choose bowler',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final player in players)
              ListTile(
                onTap: () {
                  Haptics.selection();
                  ref.read(scoringProvider.notifier).setBowler(player.id!);
                  Navigator.of(sheetContext).pop();
                },
                leading: CircleAvatar(
                  radius: 16,
                  child: Text(player.initials,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800)),
                ),
                title: Text(player.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(player.role.label,
                    style: const TextStyle(fontSize: 11.5)),
              ),
          ],
        ),
      ),
    );
  }

  void _wicketDialog() {
    final scoring = ref.read(scoringProvider);
    WicketType type = WicketType.bowled;
    int outId = scoring.strikerId;
    int runsCompleted = 0;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Wicket!',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final wicket in WicketType.values)
                        ChoiceChip(
                          label: Text(wicket.label),
                          selected: type == wicket,
                          onSelected: (_) {
                            Haptics.selection();
                            setSheetState(() => type = wicket);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (type == WicketType.runOut) ...[
                    const Text('Who is out?',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _OutToggle(
                            label: 'Striker',
                            selected: outId == scoring.strikerId,
                            onTap: () =>
                                setSheetState(() => outId = scoring.strikerId),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OutToggle(
                            label: 'Non-striker',
                            selected: outId == scoring.nonStrikerId,
                            onTap: () => setSheetState(
                                () => outId = scoring.nonStrikerId),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Runs completed',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final runs in [0, 1, 2, 3])
                          ChoiceChip(
                            label: Text('$runs'),
                            selected: runsCompleted == runs,
                            onSelected: (_) => setSheetState(
                                () => runsCompleted = runs),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        ref.read(scoringProvider.notifier).addDelivery(
                              runsBat: type == WicketType.runOut
                                  ? runsCompleted
                                  : 0,
                              wicketType: type,
                              playerOutId: outId,
                            );
                      },
                      child: const Text('Confirm wicket'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _extrasDialog(ExtraType type) {
    final isNoBall = type == ExtraType.noBall;
    int runs = isNoBall ? 0 : 1;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(type.label,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    isNoBall
                        ? 'Runs scored off the bat (plus 1 no-ball penalty)?'
                        : 'How many ${type.label.toLowerCase()} runs?',
                    style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in isNoBall ? [0, 1, 2, 4, 6] : [1, 2, 3, 4])
                        ChoiceChip(
                          label: Text('$value'),
                          selected: runs == value,
                          onSelected: (_) => setSheetState(() => runs = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        ref.read(scoringProvider.notifier).addDelivery(
                              runsBat: isNoBall ? runs : 0,
                              extraType: type,
                              extraRuns: isNoBall ? 0 : runs,
                            );
                      },
                      child: const Text('Confirm'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _endInningsConfirm() {
    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this innings?'),
        content: const Text(
            'Use this for declarations or early finishes. The next innings starts right away.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: scheme.error),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(scoringProvider.notifier).endInnings();
            },
            child: const Text('End innings'),
          ),
        ],
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scoring = ref.watch(scoringProvider);
    final teams = ref.watch(teamsProvider);

    if (!scoring.hasMatch) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scoring')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Route to result once finished.
    if (scoring.finished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/result');
      });
    }

    final match = scoring.match!;
    final innings = scoring.innings!;
    final battingTeam =
        teams.where((t) => t.id == scoring.battingTeamId).toList();
    final bowlingTeam =
        teams.where((t) => t.id == scoring.bowlingTeamId).toList();

    // Trigger prompts.
    if (scoring.needsNewBowler) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickBowler());
    }
    if (scoring.needsNewBatter) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickBatters());
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              battingTeam.isEmpty
                  ? 'Batting'
                  : '${battingTeam.first.name} batting',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'vs ${bowlingTeam.isEmpty ? '' : bowlingTeam.first.name} · ${match.oversLimit} overs',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Scorecard',
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () {
              Haptics.light();
              context.push('/match/${match.id}');
            },
          ),
          IconButton(
            tooltip: 'End innings',
            icon: const Icon(Icons.stop_circle_outlined),
            onPressed: _endInningsConfirm,
          ),
        ],
      ),
      body: scoring.inningsBreak
          ? _InningsBreakView(
              onContinue: () =>
                  ref.read(scoringProvider.notifier).startSecondInnings(),
            )
          : Column(
              children: [
                // ── Score header ───────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: AppCard(
                    animate: false,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${innings.runs}/${innings.wickets}',
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.2,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '(${Fmt.overs(innings.legalBalls)} ov)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _MiniStat(
                                    label: 'CRR',
                                    value: innings.runRate
                                        .toStringAsFixed(2)),
                                if (scoring.target > 0)
                                  _MiniStat(
                                    label: 'REQ',
                                    value: scoring.requiredRate
                                        .toStringAsFixed(2),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        if (scoring.target > 0) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: scheme.tertiaryContainer
                                  .withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Need ${scoring.runsNeeded} runs from ${scoring.ballsLeft} balls · Target ${scoring.target}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // ── This over ─────────────────────────────────────────
                _ThisOverStrip(history: scoring.history),
                const SizedBox(height: 6),

                // ── Batters + bowler ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppCard(
                    animate: false,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        _PlayerRow(
                          label: 'Striker',
                          playerId: scoring.strikerId,
                          accent: true,
                          stats: _battingLine(scoring, scoring.strikerId),
                        ),
                        _PlayerRow(
                          label: 'Non-striker',
                          playerId: scoring.nonStrikerId,
                          accent: false,
                          stats: _battingLine(scoring, scoring.nonStrikerId),
                        ),
                        Divider(color: scheme.outlineVariant, height: 14),
                        _PlayerRow(
                          label: 'Bowler',
                          playerId: scoring.bowlerId,
                          accent: false,
                          stats: _bowlingLine(scoring, scoring.bowlerId),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),

                // ── Entry pad ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final runs in [0, 1, 2, 3])
                            Expanded(
                              child: _RunButton(
                                label: '$runs',
                                onTap: scoring.readyToBall
                                    ? () => ref
                                        .read(scoringProvider.notifier)
                                        .addDelivery(runsBat: runs)
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _RunButton(
                            label: '4',
                            big: true,
                            color: scheme.primary,
                            onTap: scoring.readyToBall
                                ? () => ref
                                    .read(scoringProvider.notifier)
                                    .addDelivery(runsBat: 4)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          _RunButton(
                            label: '6',
                            big: true,
                            color: scheme.tertiary,
                            onTap: scoring.readyToBall
                                ? () => ref
                                    .read(scoringProvider.notifier)
                                    .addDelivery(runsBat: 6)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          _RunButton(
                            label: 'Wd',
                            onTap: scoring.readyToBall
                                ? () => _extrasDialog(ExtraType.wide)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          _RunButton(
                            label: 'Nb',
                            onTap: scoring.readyToBall
                                ? () => _extrasDialog(ExtraType.noBall)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _RunButton(
                            label: 'B',
                            onTap: scoring.readyToBall
                                ? () => _extrasDialog(ExtraType.bye)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          _RunButton(
                            label: 'LB',
                            onTap: scoring.readyToBall
                                ? () => _extrasDialog(ExtraType.legBye)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: _RunButton(
                              label: 'OUT',
                              big: true,
                              color: scheme.error,
                              onTap: scoring.readyToBall ? _wicketDialog : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _RunButton(
                            label: 'UNDO',
                            onTap: scoring.history.isNotEmpty
                                ? () {
                                    Haptics.error();
                                    ref.read(scoringProvider.notifier).undo();
                                  }
                                : null,
                          ),
                        ],
                      ),
                      if (!scoring.readyToBall &&
                          !scoring.needsNewBatter &&
                          !scoring.needsNewBowler) ...[
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () {
                            if (scoring.strikerId == 0) {
                              _pickOpening();
                            } else if (scoring.bowlerId == 0) {
                              _pickBowler();
                            }
                          },
                          icon: const Icon(Icons.people_alt_outlined),
                          label: Text(scoring.strikerId == 0
                              ? 'Select opening batters'
                              : 'Select opening bowler'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  String _battingLine(ScoringState scoring, int playerId) {
    if (playerId == 0) return '—';
    int runs = 0, balls = 0;
    for (final ball in scoring.history) {
      if (ball.strikerId == playerId) {
        runs += ball.runsBat;
        if (ball.isLegal) balls++;
      }
    }
    return '$runs ($balls)';
  }

  String _bowlingLine(ScoringState scoring, int playerId) {
    if (playerId == 0) return '—';
    int balls = 0, runs = 0, wickets = 0;
    for (final ball in scoring.history) {
      if (ball.bowlerId != playerId) continue;
      if (ball.isLegal) balls++;
      runs += ball.runsConceded;
      if (ball.wicketType != null && ball.wicketType!.creditedToBowler) {
        wickets++;
      }
    }
    return '${Fmt.overs(balls)}-${runs}-${wickets}';
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label ',
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant)),
          Text(value,
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ThisOverStrip extends StatelessWidget {
  final List<BallEvent> history;

  const _ThisOverStrip({required this.history});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final currentOver = history.isEmpty ? 1 : history.last.overNo;
    final thisOver = history
        .where((ball) => ball.overNo == currentOver)
        .toList();

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Center(
            child: Text(
              'Over $currentOver',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 10),
          for (final ball in thisOver) ...[
            Center(
              child: Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: ball.wicketType != null
                      ? scheme.error
                      : ball.runsBat >= 4
                          ? scheme.primary
                          : scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    ball.wicketType != null
                        ? 'W'
                        : ball.extraType == ExtraType.wide
                            ? 'Wd'
                            : ball.extraType == ExtraType.noBall
                                ? 'Nb'
                                : ball.extraType == ExtraType.bye
                                    ? 'B'
                                    : ball.extraType == ExtraType.legBye
                                        ? 'LB'
                                        : '${ball.totalRuns}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: ball.wicketType != null || ball.runsBat >= 4
                          ? Colors.white
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlayerRow extends ConsumerWidget {
  final String label;
  final int playerId;
  final bool accent;
  final String stats;

  const _PlayerRow({
    required this.label,
    required this.playerId,
    required this.accent,
    required this.stats,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final player = ref.watch(playerByIdProvider(playerId));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 30,
            decoration: BoxDecoration(
              color: accent ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant)),
                Text(
                  player?.name ?? 'Not selected',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: accent ? FontWeight.w800 : FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            stats,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _OutToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OutToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: selected ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _RunButton extends StatelessWidget {
  final String label;
  final bool big;
  final Color? color;
  final VoidCallback? onTap;

  const _RunButton({
    required this.label,
    this.big = false,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              Haptics.medium();
              onTap!();
            },
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          height: big ? 62 : 52,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: color ?? scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: color == null
                    ? scheme.outlineVariant
                    : color!.withValues(alpha: 0.5)),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: big ? 20 : 15,
                fontWeight: FontWeight.w800,
                color: color == null ? scheme.onSurface : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Innings break overlay.
class _InningsBreakView extends ConsumerWidget {
  final VoidCallback onContinue;

  const _InningsBreakView({required this.onContinue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scoring = ref.watch(scoringProvider);
    final teams = ref.watch(teamsProvider);
    final first = scoring.innings;
    final match = scoring.match;
    if (first == null || match == null) {
      return const SizedBox.shrink();
    }
    final batting =
        teams.where((t) => t.id == first.battingTeamId).toList();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded, size: 46),
              const SizedBox(height: 14),
              Text(
                'Innings break',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                batting.isEmpty
                    ? '${first.runs}/${first.wickets}'
                    : '${batting.first.name} ${first.runs}/${first.wickets} (${Fmt.overs(first.legalBalls)} ov)',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Text(
                'Target: ${first.runs + 1}',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: onContinue,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 30, vertical: 16),
                ),
                child: const Text('Start the chase'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

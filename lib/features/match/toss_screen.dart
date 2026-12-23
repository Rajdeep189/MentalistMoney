import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../models/match.dart';
import '../../models/team.dart';
import '../../providers/extras_provider.dart';
import '../../providers/matches_provider.dart';
import '../../providers/scoring_provider.dart';
import '../../providers/teams_provider.dart';
import 'match_setup_screen.dart';

/// The toss: call the coin, watch it flip, winner chooses bat or bowl.
/// (The optional predictor runs completely silently behind the scenes.)
class TossScreen extends ConsumerStatefulWidget {
  const TossScreen({super.key});

  @override
  ConsumerState<TossScreen> createState() => _TossScreenState();
}

enum _TossStage { call, flipping, choose, done }

class _TossScreenState extends ConsumerState<TossScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  _TossStage _stage = _TossStage.call;
  String _call = 'heads'; // what the calling team calls
  int _callingSide = 0; // 0 = Team A calls
  String? _coinFace;
  int? _winnerSide;
  String? _forcedDecision;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _flip() {
    Haptics.medium();
    setState(() => _stage = _TossStage.flipping);

    // Silent predictor: pre-determines face + winner when active.
    final cheat = ref.read(tossCheatProvider.notifier).consume();
    String face;
    int winnerSide;
    if (cheat != null) {
      face = cheat.face;
      winnerSide = cheat.winnerSide;
      _forcedDecision = cheat.decision;
    } else {
      final rng = math.Random();
      face = rng.nextBool() ? 'heads' : 'tails';
      final callWins = face == _call;
      winnerSide = callWins ? _callingSide : 1 - _callingSide;
      _forcedDecision = null;
    }

    _flipController.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _coinFace = face;
        _winnerSide = winnerSide;
        _stage = _TossStage.choose;
      });
      Haptics.success();
    });
  }

  Future<void> _choose(TossDecision decision) async {
    final setup = ref.read(matchSetupProvider);
    final teams = ref.read(teamsProvider);
    if (_winnerSide == null || teams.length < 2) return;
    setState(() => _starting = true);

    final winnerTeamId =
        _winnerSide == 0 ? setup.teamAId : setup.teamBId;
    final battingFirstTeamId = decision == TossDecision.bat
        ? winnerTeamId
        : (winnerTeamId == setup.teamAId ? setup.teamBId : setup.teamAId);

    await ref.read(scoringProvider.notifier).startMatch(
          teamAId: setup.teamAId,
          teamBId: setup.teamBId,
          battingFirstTeamId: battingFirstTeamId,
          tossWinnerTeamId: winnerTeamId,
          tossDecision: decision,
          oversLimit: setup.overs,
          venue: setup.venue,
          scheduledAt: setup.scheduledAt,
        );
    await ref.read(matchesProvider.notifier).refresh();
    if (mounted) context.go('/scoring');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final setup = ref.watch(matchSetupProvider);
    final teams = ref.watch(teamsProvider);

    final teamA = teams.where((t) => t.id == setup.teamAId).toList();
    final teamB = teams.where((t) => t.id == setup.teamBId).toList();
    if (teamA.isEmpty || teamB.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Toss')),
        body: const Center(child: Text('Pick your teams first.')),
      );
    }

    final winnerTeam =
        _winnerSide == 0 ? teamA.first : teamB.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coin toss'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/new-match'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          children: [
            // ── Teams row ───────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _TeamFace(
                    team: teamA.first,
                    highlighted:
                        _stage == _TossStage.choose && _winnerSide == 0 ||
                            _stage == _TossStage.call && _callingSide == 0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                Expanded(
                  child: _TeamFace(
                    team: teamB.first,
                    highlighted:
                        _stage == _TossStage.choose && _winnerSide == 1 ||
                            _stage == _TossStage.call && _callingSide == 1,
                  ),
                ),
              ],
            ),
            const Spacer(),

            // ── Coin ───────────────────────────────────────────────────
            AnimatedBuilder(
              animation: _flipController,
              builder: (context, child) {
                final angle = _flipController.value * math.pi * 6;
                final showingHeads = math.cos(angle) >= 0;
                return Transform(
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  alignment: Alignment.center,
                  child: _Coin(showHeads: showingHeads),
                );
              },
            ),
            const SizedBox(height: 26),

            // ── Stage content ─────────────────────────────────────────
            if (_stage == _TossStage.call) ...[
              Text(
                '${_callingSide == 0 ? teamA.first.name : teamB.first.name} calls',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _CallButton(
                      label: 'Heads',
                      icon: Icons.looks_one_rounded,
                      selected: _call == 'heads',
                      onTap: () => setState(() {
                        _call = 'heads';
                        _callingSide = _callingSide;
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CallButton(
                      label: 'Tails',
                      icon: Icons.looks_two_rounded,
                      selected: _call == 'tails',
                      onTap: () => setState(() => _call = 'tails'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => setState(() => _callingSide = 1 - _callingSide),
                child: const Text('Swap who calls'),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _flip,
                  icon: const Icon(Icons.sports_volleyball_rounded),
                  label: const Text('Flip the coin'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ] else if (_stage == _TossStage.flipping) ...[
              const Text(
                'Flipping…',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ] else if (_stage == _TossStage.choose) ...[
              Text(
                '${winnerTeam.name} won the toss!',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Coin: ${_coinFace == 'heads' ? 'Heads' : 'Tails'}',
                style: TextStyle(
                    fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              Text(
                '${winnerTeam.name}, choose:',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _DecisionButton(
                      label: 'Bat first',
                      icon: Icons.sports_cricket_rounded,
                      forced: _forcedDecision == 'bat',
                      onTap: () => _choose(TossDecision.bat),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DecisionButton(
                      label: 'Bowl first',
                      icon: Icons.sports_baseball_rounded,
                      forced: _forcedDecision == 'bowl',
                      onTap: () => _choose(TossDecision.bowl),
                    ),
                  ),
                ],
              ),
            ],
            const Spacer(),
            if (_starting)
              const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _TeamFace extends StatelessWidget {
  final Team team;
  final bool highlighted;

  const _TeamFace({required this.team, required this.highlighted});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: highlighted
            ? team.teamColor.withValues(alpha: 0.18)
            : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted ? team.teamColor : scheme.outlineVariant,
          width: highlighted ? 1.8 : 1,
        ),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: team.teamColor,
            child: Text(
              team.initials,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            team.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _Coin extends StatelessWidget {
  final bool showHeads;

  const _Coin({required this.showHeads});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 130,
      height: 130,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFF5C542),
            const Color(0xFFD19B22),
            const Color(0xFFF8DE7E),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD19B22).withValues(alpha: 0.5),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: Text(
          showHeads ? 'H' : 'T',
          style: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF7A5A12),
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _CallButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        Haptics.selection();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 19, color: selected ? scheme.onPrimary : scheme.onSurface),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: selected ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecisionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool forced;
  final VoidCallback onTap;

  const _DecisionButton({
    required this.label,
    required this.icon,
    required this.forced,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        Haptics.medium();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 26, color: scheme.primary),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

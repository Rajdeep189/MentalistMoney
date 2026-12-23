import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/match.dart';
import 'matches_provider.dart';
import 'settings_provider.dart';

/// ── Live scoring state ────────────────────────────────────────────────────
/// One active scoring session. Every delivery is persisted immediately so
/// the app can be killed and resumed without losing a ball. Undo simply
/// removes the last ball and recomputes the innings from the raw feed —
/// that keeps the scoreboard bulletproof.
class ScoringState {
  final MatchModel? match;
  final Innings? innings;
  final Innings? firstInnings;
  final int strikerId;
  final int nonStrikerId;
  final int bowlerId;
  final List<BallEvent> history;
  final bool needsNewBatter;
  final bool needsNewBowler;
  final bool inningsBreak;
  final bool finished;
  final String resultText;
  final int? winnerTeamId;

  const ScoringState({
    this.match,
    this.innings,
    this.firstInnings,
    this.strikerId = 0,
    this.nonStrikerId = 0,
    this.bowlerId = 0,
    this.history = const [],
    this.needsNewBatter = false,
    this.needsNewBowler = false,
    this.inningsBreak = false,
    this.finished = false,
    this.resultText = '',
    this.winnerTeamId,
  });

  bool get hasMatch => match != null && innings != null;

  bool get readyToBall =>
      hasMatch &&
      strikerId != 0 &&
      nonStrikerId != 0 &&
      bowlerId != 0 &&
      !needsNewBatter &&
      !needsNewBowler &&
      !inningsBreak &&
      !finished;

  int get battingTeamId => innings?.battingTeamId ?? 0;
  int get bowlingTeamId => innings?.bowlingTeamId ?? 0;

  /// Target for the chasing side (0 in the first innings).
  int get target => innings?.target ?? 0;

  int get runsNeeded {
    if (target <= 0 || innings == null) return 0;
    final needed = target - innings!.runs;
    return needed > 0 ? needed : 0;
  }

  int get ballsLeft {
    if (match == null || innings == null) return 0;
    final left = match!.oversLimit * 6 - innings!.legalBalls;
    return left > 0 ? left : 0;
  }

  double get requiredRate {
    if (ballsLeft == 0 || runsNeeded == 0) return 0;
    return runsNeeded / (ballsLeft / 6.0);
  }

  ScoringState copyWith({
    MatchModel? match,
    Innings? innings,
    Innings? firstInnings,
    int? strikerId,
    int? nonStrikerId,
    int? bowlerId,
    List<BallEvent>? history,
    bool? needsNewBatter,
    bool? needsNewBowler,
    bool? inningsBreak,
    bool? finished,
    String? resultText,
    int? winnerTeamId,
  }) {
    return ScoringState(
      match: match ?? this.match,
      innings: innings ?? this.innings,
      firstInnings: firstInnings ?? this.firstInnings,
      strikerId: strikerId ?? this.strikerId,
      nonStrikerId: nonStrikerId ?? this.nonStrikerId,
      bowlerId: bowlerId ?? this.bowlerId,
      history: history ?? this.history,
      needsNewBatter: needsNewBatter ?? this.needsNewBatter,
      needsNewBowler: needsNewBowler ?? this.needsNewBowler,
      inningsBreak: inningsBreak ?? this.inningsBreak,
      finished: finished ?? this.finished,
      resultText: resultText ?? this.resultText,
      winnerTeamId: winnerTeamId ?? this.winnerTeamId,
    );
  }
}

class ScoringNotifier extends StateNotifier<ScoringState> {
  ScoringNotifier(this._ref) : super(const ScoringState());

  final Ref _ref;

  MatchSettings get _settings => _ref.read(settingsProvider);

  /// Creates the match + first innings and arms the scorer.
  Future<void> startMatch({
    required int teamAId,
    required int teamBId,
    required int battingFirstTeamId,
    required int tossWinnerTeamId,
    required TossDecision tossDecision,
    int? oversLimit,
    String? venue,
    DateTime? scheduledAt,
    bool isSample = false,
  }) async {
    final bowlingFirstTeamId =
        battingFirstTeamId == teamAId ? teamBId : teamAId;
    final match = await _ref.read(matchesProvider.notifier).add(
          MatchModel(
            teamAId: teamAId,
            teamBId: teamBId,
            oversLimit: oversLimit ?? _settings.defaultOvers,
            venue: venue ?? _settings.defaultVenue,
            scheduledAt: scheduledAt ?? DateTime.now(),
            status: MatchStatus.live,
            tossWinnerTeamId: tossWinnerTeamId,
            tossDecision: tossDecision,
            battingFirstTeamId: battingFirstTeamId,
            isSample: isSample,
          ),
        );

    final innings = await DbHelper.instance.insertInningsAndReturn(Innings(
      matchId: match.id!,
      inningsNo: 1,
      battingTeamId: battingFirstTeamId,
      bowlingTeamId: bowlingFirstTeamId,
    ));

    state = ScoringState(
      match: match,
      innings: innings,
      history: const [],
    );
    await _ref.read(matchesProvider.notifier).upsertInnings(innings);
  }

  /// Re-arms the scorer for a previously saved live match.
  Future<void> resumeMatch(MatchModel match) async {
    final inningsList = await DbHelper.instance.getInnings(match.id!);
    if (inningsList.isEmpty) return;
    final current = inningsList.last;
    final first = inningsList.length > 1 ? inningsList.first : null;
    final balls = await DbHelper.instance.getBalls(current.id!);
    int striker = 0, nonStriker = 0, bowler = 0;
    if (balls.isNotEmpty) {
      striker = balls.last.strikerId;
      nonStriker = balls.last.nonStrikerId;
      bowler = balls.last.bowlerId;
    }
    state = ScoringState(
      match: match,
      innings: current,
      firstInnings: first,
      strikerId: striker,
      nonStrikerId: nonStriker,
      bowlerId: bowler,
      history: balls,
    );
  }

  void setBatters({required int strikerId, required int nonStrikerId}) {
    state = state.copyWith(strikerId: strikerId, nonStrikerId: nonStrikerId);
  }

  void setBowler(int bowlerId) {
    state = state.copyWith(bowlerId: bowlerId, needsNewBowler: false);
  }

  /// Replaces the dismissed batter with the chosen player.
  void setNextBatter(int playerId) {
    final innings = state.innings;
    if (innings == null) return;
    final outId = state.history.isEmpty
        ? 0
        : (state.history.last.playerOutId ?? state.history.last.strikerId);
    if (state.strikerId == outId) {
      state = state.copyWith(strikerId: playerId, needsNewBatter: false);
    } else {
      state = state.copyWith(nonStrikerId: playerId, needsNewBatter: false);
    }
  }

  /// Records one delivery. This is the single write path of the scorer.
  Future<void> addDelivery({
    int runsBat = 0,
    ExtraType extraType = ExtraType.none,
    int extraRuns = 0,
    WicketType? wicketType,
    int? playerOutId,
  }) async {
    final innings = state.innings;
    if (innings == null || innings.id == null) return;

    final legalBalls = innings.legalBalls;
    final ball = BallEvent(
      inningsId: innings.id!,
      overNo: legalBalls ~/ 6 + 1,
      ballInOver: legalBalls % 6 + 1,
      strikerId: state.strikerId,
      nonStrikerId: state.nonStrikerId,
      bowlerId: state.bowlerId,
      runsBat: runsBat,
      extraType: extraType,
      extraRuns: extraRuns,
      wicketType: wicketType,
      playerOutId: playerOutId,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await DbHelper.instance.insertBall(ball);

    // Strike rotation.
    var striker = state.strikerId;
    var nonStriker = state.nonStrikerId;
    if (runsBat.isOdd) {
      final tmp = striker;
      striker = nonStriker;
      nonStriker = tmp;
    }

    final updated = await _recomputeInnings(innings);
    var needsNewBatter = wicketType != null;
    var needsNewBowler = false;

    if (ball.isLegal && updated.legalBalls % 6 == 0 && !_inningsOver(updated)) {
      final tmp = striker;
      striker = nonStriker;
      nonStriker = tmp;
      needsNewBowler = true;
    }

    final history = await DbHelper.instance.getBalls(innings.id!);
    state = state.copyWith(
      innings: updated,
      strikerId: striker,
      nonStrikerId: nonStriker,
      history: history,
      needsNewBatter: needsNewBatter && !_inningsOver(updated),
      needsNewBowler: needsNewBowler,
    );
    await _ref.read(matchesProvider.notifier).upsertInnings(updated);
    await _checkInningsEnd(updated);
  }

  /// Removes the last ball and restores the previous state.
  Future<void> undo() async {
    final innings = state.innings;
    if (innings == null || innings.id == null || state.history.isEmpty) return;
    final last = state.history.last;
    await DbHelper.instance.deleteBall(last.id!);
    final updated = await _recomputeInnings(innings);
    final history = await DbHelper.instance.getBalls(innings.id!);
    state = state.copyWith(
      innings: updated,
      history: history,
      strikerId: last.strikerId,
      nonStrikerId: last.nonStrikerId,
      bowlerId: last.bowlerId,
      needsNewBatter: false,
      needsNewBowler: false,
    );
    await _ref.read(matchesProvider.notifier).upsertInnings(updated);
  }

  /// Recomputes the innings counters from the raw ball feed.
  Future<Innings> _recomputeInnings(Innings innings) async {
    final balls = await DbHelper.instance.getBalls(innings.id!);
    var runs = 0, wickets = 0, legalBalls = 0;
    var wides = 0, noBalls = 0, byes = 0, legByes = 0;
    for (final ball in balls) {
      runs += ball.totalRuns;
      if (ball.wicketType != null) wickets++;
      if (ball.isLegal) legalBalls++;
      switch (ball.extraType) {
        case ExtraType.wide:
          wides += 1 + ball.extraRuns;
        case ExtraType.noBall:
          noBalls += 1;
        case ExtraType.bye:
          byes += ball.extraRuns;
        case ExtraType.legBye:
          legByes += ball.extraRuns;
        case ExtraType.none:
          break;
      }
    }
    final updated = innings.copyWith(
      runs: runs,
      wickets: wickets,
      legalBalls: legalBalls,
      wides: wides,
      noBalls: noBalls,
      byes: byes,
      legByes: legByes,
    );
    if (updated.id != null) {
      await DbHelper.instance.updateInnings(updated);
    }
    return updated;
  }

  bool _inningsOver(Innings innings) {
    final maxWickets = _settings.playersPerTeam - 1;
    if (innings.wickets >= maxWickets) return true;
    if (innings.legalBalls >= (state.match?.oversLimit ?? 20) * 6) return true;
    if (innings.target > 0 && innings.runs >= innings.target) return true;
    return false;
  }

  Future<void> _checkInningsEnd(Innings innings) async {
    if (!_inningsOver(innings)) return;
    if (innings.inningsNo == 1) {
      state = state.copyWith(inningsBreak: true, needsNewBatter: false, needsNewBowler: false);
      return;
    }
    await _finishMatch(innings);
  }

  /// Manual "End innings" for declarations / early finishes.
  Future<void> endInnings() async {
    final innings = state.innings;
    if (innings == null) return;
    if (innings.inningsNo == 1) {
      state = state.copyWith(inningsBreak: true, needsNewBatter: false, needsNewBowler: false);
    } else {
      await _finishMatch(innings);
    }
  }

  /// Rolls into the chase.
  Future<void> startSecondInnings() async {
    final match = state.match;
    final first = state.innings;
    if (match == null || first == null || match.id == null) return;
    final battingSecond = first.battingTeamId == match.teamAId
        ? match.teamBId
        : match.teamAId;
    final innings = await DbHelper.instance.insertInningsAndReturn(Innings(
      matchId: match.id!,
      inningsNo: 2,
      battingTeamId: battingSecond,
      bowlingTeamId: first.battingTeamId,
      target: first.runs + 1,
    ));
    state = ScoringState(
      match: match,
      innings: innings,
      firstInnings: first,
      history: const [],
    );
    await _ref.read(matchesProvider.notifier).upsertInnings(innings);
  }

  Future<void> _finishMatch(Innings second) async {
    final match = state.match;
    final first = state.firstInnings;
    if (match == null || first == null) return;

    final maxWickets = _settings.playersPerTeam - 1;
    int? winner;
    String result;
    if (second.runs > first.runs) {
      winner = second.battingTeamId;
      result = 'won by ${maxWickets - second.wickets} wickets';
    } else if (second.runs < first.runs) {
      winner = first.battingTeamId;
      result = 'won by ${first.runs - second.runs} runs';
    } else {
      winner = null;
      result = 'match tied';
    }

    final updated = match.copyWith(
      status: MatchStatus.finished,
      winnerTeamId: winner,
      resultSummary: result,
    );
    await _ref.read(matchesProvider.notifier).update(updated);
    state = state.copyWith(
      match: updated,
      finished: true,
      resultText: result,
      winnerTeamId: winner,
      needsNewBatter: false,
      needsNewBowler: false,
    );
  }

  /// Clears the session (back to home after a match).
  void reset() {
    state = const ScoringState();
  }
}

final scoringProvider =
    StateNotifierProvider<ScoringNotifier, ScoringState>((ref) {
  return ScoringNotifier(ref);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/match.dart';

/// Per-innings snapshot used across lists, tiles and analytics.
class InningsSummary {
  final int inningsId;
  final int inningsNo;
  final int battingTeamId;
  final int bowlingTeamId;
  final int runs;
  final int wickets;
  final int legalBalls;

  const InningsSummary({
    required this.inningsId,
    required this.inningsNo,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.runs,
    required this.wickets,
    required this.legalBalls,
  });

  String get score => wickets > 0 ? '$runs/$wickets' : '$runs';
}

class MatchSummary {
  final MatchModel match;
  final List<InningsSummary> innings;

  const MatchSummary({required this.match, required this.innings});

  InningsSummary? get first => innings.isEmpty ? null : innings.first;

  InningsSummary? get second => innings.length > 1 ? innings[1] : null;

  int get totalRuns =>
      innings.fold(0, (sum, item) => sum + item.runs);

  int get totalWickets =>
      innings.fold(0, (sum, item) => sum + item.wickets);

  /// "ABC 184/6 · XYZ 172/8" style line.
  String get scoreLine {
    final parts = <String>[];
    for (final item in innings) {
      parts.add('${item.runs}/${item.wickets}');
    }
    return parts.join('  ·  ');
  }

  bool teamWon(int teamId) => match.winnerTeamId == teamId;

  bool teamPlayed(int teamId) =>
      match.teamAId == teamId || match.teamBId == teamId;
}

class MatchesData {
  final List<MatchModel> matches;
  final Map<int, List<Innings>> inningsByMatch;

  const MatchesData({
    this.matches = const [],
    this.inningsByMatch = const {},
  });

  MatchSummary summaryOf(MatchModel match) {
    final innings = (inningsByMatch[match.id] ?? const <Innings>[])
        .map((i) => InningsSummary(
              inningsId: i.id ?? 0,
              inningsNo: i.inningsNo,
              battingTeamId: i.battingTeamId,
              bowlingTeamId: i.bowlingTeamId,
              runs: i.runs,
              wickets: i.wickets,
              legalBalls: i.legalBalls,
            ))
        .toList()
      ..sort((a, b) => a.inningsNo.compareTo(b.inningsNo));
    return MatchSummary(match: match, innings: innings);
  }

  MatchModel? get liveMatch {
    for (final match in matches) {
      if (match.status == MatchStatus.live) return match;
    }
    return null;
  }

  /// Matches scheduled on the same calendar day (newest first).
  List<MatchModel> matchesOn(DateTime date) {
    return matches.where((match) {
      final d = match.scheduledAt;
      return d.year == date.year && d.month == date.month && d.day == date.day;
    }).toList();
  }

  /// Team record across finished matches.
  ({int played, int won, int lost, int tied}) recordFor(int teamId) {
    var played = 0, won = 0, lost = 0, tied = 0;
    for (final match in matches) {
      if (match.status != MatchStatus.finished) continue;
      if (match.teamAId != teamId && match.teamBId != teamId) continue;
      played++;
      if (match.winnerTeamId == null) {
        tied++;
      } else if (match.winnerTeamId == teamId) {
        won++;
      } else {
        lost++;
      }
    }
    return (played: played, won: won, lost: lost, tied: tied);
  }
}

class MatchesNotifier extends StateNotifier<MatchesData> {
  MatchesNotifier() : super(const MatchesData()) {
    refresh();
  }

  Future<void> refresh() async {
    final matches = await DbHelper.instance.getMatches();
    final byMatch = <int, List<Innings>>{};
    for (final match in matches) {
      if (match.id != null) {
        byMatch[match.id!] = await DbHelper.instance.getInnings(match.id!);
      }
    }
    state = MatchesData(matches: matches, inningsByMatch: byMatch);
  }

  Future<MatchModel> add(MatchModel match) async {
    final id = await DbHelper.instance.insertMatch(match);
    final created = match.copyWith(id: id);
    await refresh();
    return created;
  }

  Future<void> update(MatchModel match) async {
    await DbHelper.instance.updateMatch(match);
    await refresh();
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteMatch(id);
    await refresh();
  }

  /// Called by the scoring engine after every ball so the dashboard
  /// counters stay in sync.
  Future<void> upsertInnings(Innings innings) async {
    if (innings.id != null) {
      await DbHelper.instance.updateInnings(innings);
    }
    final byMatch = Map<int, List<Innings>>.from(state.inningsByMatch);
    final list = [...(byMatch[innings.matchId] ?? const <Innings>[])];
    final index = list.indexWhere((item) => item.id == innings.id);
    if (index >= 0) {
      list[index] = innings;
    } else {
      list.add(innings);
    }
    byMatch[innings.matchId] = list;
    state = MatchesData(matches: state.matches, inningsByMatch: byMatch);
  }
}

final matchesProvider =
    StateNotifierProvider<MatchesNotifier, MatchesData>((ref) {
  return MatchesNotifier();
});

/// The current live match (or null).
final liveMatchProvider = Provider<MatchModel?>((ref) {
  return ref.watch(matchesProvider).liveMatch;
});

/// Finished matches, newest first.
final recentMatchesProvider = Provider<List<MatchModel>>((ref) {
  return ref
      .watch(matchesProvider)
      .matches
      .where((match) => match.status == MatchStatus.finished)
      .toList();
});

import '../database/db_helper.dart';
import '../../models/match.dart';
import '../../models/player.dart';

/// ── Stats engine ──────────────────────────────────────────────────────────
/// Career and per-innings aggregates computed from the raw ball feed.
/// Everything is local math — fast enough to run on every screen build.

class BattingStats {
  final int playerId;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final int innings;
  final int outs;
  final int highScore;
  final bool highScoreNotOut;

  const BattingStats({
    required this.playerId,
    required this.runs,
    required this.balls,
    required this.fours,
    required this.sixes,
    required this.innings,
    required this.outs,
    required this.highScore,
    required this.highScoreNotOut,
  });

  double get average => outs == 0 ? runs.toDouble() : runs / outs;

  double get strikeRate => balls == 0 ? 0 : runs / balls * 100;

  String get highScoreStr =>
      highScoreNotOut ? '$highScore*' : '$highScore';
}

class BowlingStats {
  final int playerId;
  final int balls;
  final int runsConceded;
  final int wickets;

  const BowlingStats({
    required this.playerId,
    required this.balls,
    required this.runsConceded,
    required this.wickets,
  });

  double get economy => balls == 0 ? 0 : runsConceded / (balls / 6.0);

  double get average =>
      wickets == 0 ? runsConceded.toDouble() : runsConceded / wickets;
}

/// One batting performance in a single innings (for "top scores").
class BattingGame {
  final int playerId;
  final int matchId;
  final int inningsId;
  final int runs;
  final int balls;
  final bool notOut;

  const BattingGame({
    required this.playerId,
    required this.matchId,
    required this.inningsId,
    required this.runs,
    required this.balls,
    required this.notOut,
  });
}

/// One bowling performance in a single innings (for "top spells").
class BowlingGame {
  final int playerId;
  final int matchId;
  final int inningsId;
  final int wickets;
  final int runsConceded;
  final int balls;

  const BowlingGame({
    required this.playerId,
    required this.matchId,
    required this.inningsId,
    required this.wickets,
    required this.runsConceded,
    required this.balls,
  });

  String get figure => '$wickets/$runsConceded';
}

class StatsEngine {
  StatsEngine._();

  /// All batting performances, one per player-innings.
  static Future<List<BattingGame>> _battingGames() async {
    final inningsRows = await DbHelper.instance.getAllInnings();
    final matchOfInnings = <int, int>{};
    for (final row in inningsRows) {
      if (row.id != null) matchOfInnings[row.id!] = row.matchId;
    }
    final balls = await DbHelper.instance.getAllBalls();
    final byInningsPlayer = <String, _BatAgg>{};
    for (final ball in balls) {
      if (ball.strikerId == 0) continue;
      final key = '${ball.inningsId}_${ball.strikerId}';
      final agg = byInningsPlayer.putIfAbsent(
        key,
        () => _BatAgg(
          playerId: ball.strikerId,
          matchId: matchOfInnings[ball.inningsId] ?? 0,
          inningsId: ball.inningsId,
        ),
      );
      agg.runs += ball.runsBat;
      if (ball.isLegal) agg.balls++;
      if (ball.runsBat == 4) agg.fours++;
      if (ball.runsBat == 6) agg.sixes++;
      if (ball.wicketType != null && ball.playerOutId == ball.strikerId) {
        agg.out = true;
      }
    }
    return [
      for (final agg in byInningsPlayer.values)
        BattingGame(
          playerId: agg.playerId,
          matchId: agg.matchId,
          inningsId: agg.inningsId,
          runs: agg.runs,
          balls: agg.balls,
          notOut: !agg.out,
        ),
    ];
  }

  /// Career batting leaderboard.
  static Future<List<BattingStats>> topBatters({int limit = 100}) async {
    final games = await _battingGames();
    final byPlayer = <int, _CareerBat>{};
    for (final game in games) {
      final career = byPlayer.putIfAbsent(game.playerId, () => _CareerBat());
      career.runs += game.runs;
      career.balls += game.balls;
      career.innings++;
      if (!game.notOut) career.outs++;
      if (game.runs > career.highScore ||
          (game.runs == career.highScore && game.notOut)) {
        career.highScore = game.runs;
        career.highScoreNotOut = game.notOut;
      }
    }
    final result = byPlayer.entries.map((entry) {
      final c = entry.value;
      return BattingStats(
        playerId: entry.key,
        runs: c.runs,
        balls: c.balls,
        fours: c.fours,
        sixes: c.sixes,
        innings: c.innings,
        outs: c.outs,
        highScore: c.highScore,
        highScoreNotOut: c.highScoreNotOut,
      );
    }).toList()
      ..sort((a, b) => b.runs.compareTo(a.runs));
    return result.take(limit).toList();
  }

  /// Career bowling leaderboard.
  static Future<List<BowlingStats>> topBowlers({int limit = 100}) async {
    final balls = await DbHelper.instance.getAllBalls();
    final byPlayer = <int, _CareerBowl>{};
    for (final ball in balls) {
      if (ball.bowlerId == 0) continue;
      final career = byPlayer.putIfAbsent(ball.bowlerId, () => _CareerBowl());
      if (ball.isLegal) career.balls++;
      career.runsConceded += ball.runsConceded;
      if (ball.wicketType != null && ball.wicketType!.creditedToBowler) {
        career.wickets++;
      }
    }
    final result = byPlayer.entries.map((entry) {
      final c = entry.value;
      return BowlingStats(
        playerId: entry.key,
        balls: c.balls,
        runsConceded: c.runsConceded,
        wickets: c.wickets,
      );
    }).toList()
      ..sort((a, b) {
        if (b.wickets != a.wickets) return b.wickets.compareTo(a.wickets);
        return a.runsConceded.compareTo(b.runsConceded);
      });
    return result.take(limit).toList();
  }

  /// Best individual scores across matches (for "Top bat" first look).
  static Future<List<BattingGame>> bestScores({int limit = 5}) async {
    final games = await _battingGames();
    games.sort((a, b) => b.runs.compareTo(a.runs));
    return games.take(limit).toList();
  }

  /// Best bowling spells (for "Top ball" first look).
  static Future<List<BowlingGame>> bestSpells({int limit = 5}) async {
    final inningsRows = await DbHelper.instance.getAllInnings();
    final matchOfInnings = <int, int>{};
    for (final row in inningsRows) {
      if (row.id != null) matchOfInnings[row.id!] = row.matchId;
    }
    final balls = await DbHelper.instance.getAllBalls();
    final byInnings = <String, _SpellAgg>{};
    for (final ball in balls) {
      if (ball.bowlerId == 0) continue;
      final key = '${ball.inningsId}_${ball.bowlerId}';
      final agg = byInnings.putIfAbsent(
        key,
        () => _SpellAgg(playerId: ball.bowlerId, inningsId: ball.inningsId),
      );
      if (ball.isLegal) agg.balls++;
      agg.runsConceded += ball.runsConceded;
      if (ball.wicketType != null && ball.wicketType!.creditedToBowler) {
        agg.wickets++;
      }
    }
    final result = byInnings.values.map((agg) {
      return BowlingGame(
        playerId: agg.playerId,
        matchId: matchOfInnings[agg.inningsId] ?? 0,
        inningsId: agg.inningsId,
        wickets: agg.wickets,
        runsConceded: agg.runsConceded,
        balls: agg.balls,
      );
    }).toList()
      ..sort((a, b) {
        if (b.wickets != a.wickets) return b.wickets.compareTo(a.wickets);
        return a.runsConceded.compareTo(b.runsConceded);
      });
    return result.take(limit).toList();
  }
}

class _BatAgg {
  final int playerId;
  final int matchId;
  final int inningsId;
  int runs = 0;
  int balls = 0;
  int fours = 0;
  int sixes = 0;
  bool out = false;

  _BatAgg({required this.playerId, required this.matchId, required this.inningsId});
}

class _CareerBat {
  int runs = 0;
  int balls = 0;
  int fours = 0;
  int sixes = 0;
  int innings = 0;
  int outs = 0;
  int highScore = 0;
  bool highScoreNotOut = false;
}

class _CareerBowl {
  int balls = 0;
  int runsConceded = 0;
  int wickets = 0;
}

class _SpellAgg {
  final int playerId;
  final int inningsId;
  int balls = 0;
  int runsConceded = 0;
  int wickets = 0;

  _SpellAgg({required this.playerId, required this.inningsId});
}

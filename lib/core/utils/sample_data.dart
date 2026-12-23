import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/match.dart';
import '../../models/player.dart';
import '../../models/team.dart';
import '../../providers/matches_provider.dart';
import '../../providers/players_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/teams_provider.dart';
import '../database/db_helper.dart';
import '../database/prefs_service.dart';

/// ── Sample data ───────────────────────────────────────────────────────────
/// One tap loads an easy-to-understand demo season (two teams, squads,
/// eight finished matches with full ball-by-ball logs and one live match).
/// An "Exit sample data" banner stays on top until it is removed.
class SampleData {
  SampleData._();

  static const _teamColors = [0xFF1D4ED8, 0xFFDC2626];

  static Future<void> load(WidgetRef ref) async {
    final random = math.Random(42);
    final now = DateTime.now();

    // ── Teams + squads ─────────────────────────────────────────────────
    final teams = <Team>[];
    const teamDefs = [
      ('Blue Strikers', 'BLU'),
      ('Red Rangers', 'RED'),
    ];
    for (var i = 0; i < teamDefs.length; i++) {
      final team = await ref.read(teamsProvider.notifier).add(Team(
            name: teamDefs[i].$1,
            shortCode: teamDefs[i].$2,
            color: _teamColors[i],
            isSample: true,
          ));
      teams.add(team);
    }

    const firstNames = [
      'Arjun', 'Rohan', 'Vikram', 'Aditya', 'Karan', 'Rahul',
      'Suresh', 'Manish', 'Deepak', 'Ashwin', 'Yusuf', 'Irfan',
    ];
    const lastNames = [
      'Sharma', 'Verma', 'Patel', 'Singh', 'Khan', 'Reddy',
      'Iyer', 'Nair', 'Gupta', 'Mehta', 'Joshi', 'Rao',
    ];
    final playersByTeam = <int, List<Player>>{};
    for (var t = 0; t < teams.length; t++) {
      final squad = <Player>[];
      for (var p = 0; p < 11; p++) {
        final role = p < 5
            ? PlayerRole.batsman
            : p < 8
                ? PlayerRole.bowler
                : p == 8
                    ? PlayerRole.allRounder
                    : p == 9
                        ? PlayerRole.wicketKeeper
                        : PlayerRole.batsman;
        final player = await ref.read(playersProvider.notifier).add(Player(
              teamId: teams[t].id!,
              name: '${firstNames[(p + t * 4) % firstNames.length]} '
                  '${lastNames[(p * 3 + t) % lastNames.length]}',
              role: role,
              jersey: p + 1,
              isSample: true,
            ));
        squad.add(player);
      }
      playersByTeam[teams[t].id!] = squad;
    }

    // ── Matches ────────────────────────────────────────────────────────
    for (var m = 0; m < 8; m++) {
      final day = now.subtract(Duration(days: 20 - m * 2 + random.nextInt(2)));
      await _simulateMatch(
        ref,
        random,
        teams,
        playersByTeam,
        scheduledAt: DateTime(day.year, day.month, day.day, 15, 30),
        isSample: true,
        truncateAfterOvers: null,
      );
    }

    // One live match for the home "Live" card.
    await _simulateMatch(
      ref,
      random,
      teams,
      playersByTeam,
      scheduledAt: now,
      isSample: true,
      truncateAfterOvers: 12,
    );

    await PrefsService.instance.setSampleDataActive(true);
    ref.read(sampleDataActiveProvider.notifier).state = true;
    await ref.read(matchesProvider.notifier).refresh();
  }

  static Future<void> exit(WidgetRef ref) async {
    await DbHelper.instance.deleteSampleData();
    await PrefsService.instance.setSampleDataActive(false);
    ref.read(sampleDataActiveProvider.notifier).state = false;
    await ref.read(teamsProvider.notifier).refresh();
    await ref.read(playersProvider.notifier).refresh();
    await ref.read(matchesProvider.notifier).refresh();
  }

  /// Plays out (or truncates) one match with realistic ball-by-ball data.
  static Future<void> _simulateMatch(
    WidgetRef ref,
    math.Random random,
    List<Team> teams,
    Map<int, List<Player>> playersByTeam, {
    required DateTime scheduledAt,
    required bool isSample,
    int? truncateAfterOvers,
  }) async {
    final db = DbHelper.instance;
    final teamA = teams[0];
    final teamB = teams[1];
    final battingFirst = random.nextBool() ? teamA : teamB;
    final bowlingFirst = battingFirst.id == teamA.id ? teamB : teamA;
    final maxWickets = 10; // 11-player squads

    final match = await ref.read(matchesProvider.notifier).add(MatchModel(
          teamAId: teamA.id!,
          teamBId: teamB.id!,
          oversLimit: 20,
          venue: 'Sample Stadium',
          scheduledAt: scheduledAt,
          status: truncateAfterOvers != null
              ? MatchStatus.live
              : MatchStatus.finished,
          tossWinnerTeamId: battingFirst.id,
          tossDecision: TossDecision.bat,
          battingFirstTeamId: battingFirst.id,
          isSample: isSample,
        ));

    Future<Innings> playInnings(
        int inningsNo, Team batting, Team bowling, int target) async {
      var innings = await db.insertInningsAndReturn(Innings(
        matchId: match.id!,
        inningsNo: inningsNo,
        battingTeamId: batting.id!,
        bowlingTeamId: bowling.id!,
        target: target,
      ));
      final batters = playersByTeam[batting.id!]!;
      final bowlers = playersByTeam[bowling.id!]!;

      var strikerIdx = 0;
      var nonStrikerIdx = 1;
      var nextBatterIdx = 2;
      var runs = 0, wickets = 0, legalBalls = 0;

      while (true) {
        if (truncateAfterOvers != null && legalBalls >= truncateAfterOvers * 6) {
          break;
        }
        if (wickets >= maxWickets) break;
        if (legalBalls >= 20 * 6) break;
        if (target > 0 && runs >= target) break;

        final bowler = bowlers[(legalBalls ~/ 6) % bowlers.length];
        final roll = random.nextDouble();
        final ballNo = legalBalls % 6 + 1;
        final overNo = legalBalls ~/ 6 + 1;

        BallEvent ball;
        if (roll < 0.04) {
          // Wide
          ball = BallEvent(
            inningsId: innings.id!,
            overNo: overNo,
            ballInOver: ballNo,
            strikerId: batters[strikerIdx].id!,
            nonStrikerId: batters[nonStrikerIdx].id!,
            bowlerId: bowler.id!,
            extraType: ExtraType.wide,
            extraRuns: 1,
          );
          runs += 1;
        } else if (roll < 0.06) {
          // No-ball with a single
          ball = BallEvent(
            inningsId: innings.id!,
            overNo: overNo,
            ballInOver: ballNo,
            strikerId: batters[strikerIdx].id!,
            nonStrikerId: batters[nonStrikerIdx].id!,
            bowlerId: bowler.id!,
            runsBat: 1,
            extraType: ExtraType.noBall,
          );
          runs += 2;
        } else if (roll < 0.10) {
          // Wicket (legal delivery)
          ball = BallEvent(
            inningsId: innings.id!,
            overNo: overNo,
            ballInOver: ballNo,
            strikerId: batters[strikerIdx].id!,
            nonStrikerId: batters[nonStrikerIdx].id!,
            bowlerId: bowler.id!,
            wicketType: WicketType.values[random.nextInt(3)],
            playerOutId: batters[strikerIdx].id!,
          );
          await db.insertBall(ball);
          wickets++;
          legalBalls++;
          if (wickets < maxWickets && nextBatterIdx < batters.length) {
            strikerIdx = nextBatterIdx++;
          }
          continue;
        } else {
          final runOptions = [0, 0, 0, 1, 1, 1, 2, 2, 3, 4, 4, 6];
          final runsBat = runOptions[random.nextInt(runOptions.length)];
          ball = BallEvent(
            inningsId: innings.id!,
            overNo: overNo,
            ballInOver: ballNo,
            strikerId: batters[strikerIdx].id!,
            nonStrikerId: batters[nonStrikerIdx].id!,
            bowlerId: bowler.id!,
            runsBat: runsBat,
          );
          runs += runsBat;
          legalBalls++;
          if (runsBat.isOdd) {
            final tmp = strikerIdx;
            strikerIdx = nonStrikerIdx;
            nonStrikerIdx = tmp;
          }
        }
        await db.insertBall(ball);
      }

      innings = innings.copyWith(
        runs: runs,
        wickets: wickets,
        legalBalls: legalBalls,
      );
      await db.updateInnings(innings);
      return innings;
    }

    final first = await playInnings(1, battingFirst, bowlingFirst, 0);
    if (truncateAfterOvers != null) {
      await ref.read(matchesProvider.notifier).refresh();
      return;
    }

    final second = await playInnings(
        2, bowlingFirst, battingFirst, first.runs + 1);

    int? winner;
    String result;
    if (second.runs > first.runs) {
      winner = second.battingTeamId;
      result = 'won by ${maxWickets - second.wickets} wickets';
    } else if (second.runs < first.runs) {
      winner = first.battingTeamId;
      result = 'won by ${first.runs - second.runs} runs';
    } else {
      result = 'match tied';
    }

    await ref.read(matchesProvider.notifier).update(match.copyWith(
          status: MatchStatus.finished,
          winnerTeamId: winner,
          resultSummary: result,
        ));
  }
}

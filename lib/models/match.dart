enum MatchStatus { scheduled, live, finished }

extension MatchStatusX on MatchStatus {
  String get label => switch (this) {
        MatchStatus.scheduled => 'Scheduled',
        MatchStatus.live => 'Live',
        MatchStatus.finished => 'Finished',
      };

  static MatchStatus fromString(String? raw) {
    for (final status in MatchStatus.values) {
      if (status.name == raw) return status;
    }
    return MatchStatus.scheduled;
  }
}

enum TossDecision { bat, bowl }

extension TossDecisionX on TossDecision {
  String get label => switch (this) {
        TossDecision.bat => 'Bat',
        TossDecision.bowl => 'Bowl',
      };

  static TossDecision fromString(String? raw) {
    for (final decision in TossDecision.values) {
      if (decision.name == raw) return decision;
    }
    return TossDecision.bat;
  }
}

class MatchModel {
  final int? id;
  final int teamAId;
  final int teamBId;
  final int oversLimit;
  final String venue;
  final DateTime scheduledAt;
  final MatchStatus status;
  final int? tossWinnerTeamId;
  final TossDecision? tossDecision;
  final int? battingFirstTeamId;
  final int? winnerTeamId;
  final String resultSummary;
  final int? motmPlayerId;
  final bool isSample;
  final int createdAt;

  const MatchModel({
    this.id,
    required this.teamAId,
    required this.teamBId,
    this.oversLimit = 20,
    this.venue = '',
    required this.scheduledAt,
    this.status = MatchStatus.scheduled,
    this.tossWinnerTeamId,
    this.tossDecision,
    this.battingFirstTeamId,
    this.winnerTeamId,
    this.resultSummary = '',
    this.motmPlayerId,
    this.isSample = false,
    this.createdAt = 0,
  });

  MatchModel copyWith({
    int? id,
    int? teamAId,
    int? teamBId,
    int? oversLimit,
    String? venue,
    DateTime? scheduledAt,
    MatchStatus? status,
    int? tossWinnerTeamId,
    TossDecision? tossDecision,
    int? battingFirstTeamId,
    int? winnerTeamId,
    String? resultSummary,
    int? motmPlayerId,
    bool? isSample,
    int? createdAt,
  }) {
    return MatchModel(
      id: id ?? this.id,
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      oversLimit: oversLimit ?? this.oversLimit,
      venue: venue ?? this.venue,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      tossWinnerTeamId: tossWinnerTeamId ?? this.tossWinnerTeamId,
      tossDecision: tossDecision ?? this.tossDecision,
      battingFirstTeamId: battingFirstTeamId ?? this.battingFirstTeamId,
      winnerTeamId: winnerTeamId ?? this.winnerTeamId,
      resultSummary: resultSummary ?? this.resultSummary,
      motmPlayerId: motmPlayerId ?? this.motmPlayerId,
      isSample: isSample ?? this.isSample,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'team_a_id': teamAId,
        'team_b_id': teamBId,
        'overs_limit': oversLimit,
        'venue': venue,
        'scheduled_at': scheduledAt.millisecondsSinceEpoch,
        'status': status.name,
        'toss_winner_team_id': tossWinnerTeamId,
        'toss_decision': tossDecision?.name,
        'batting_first_team_id': battingFirstTeamId,
        'winner_team_id': winnerTeamId,
        'result_summary': resultSummary,
        'motm_player_id': motmPlayerId,
        'is_sample': isSample ? 1 : 0,
        'created_at': createdAt,
      };

  factory MatchModel.fromMap(Map<String, Object?> map) => MatchModel(
        id: map['id'] as int?,
        teamAId: map['team_a_id'] as int,
        teamBId: map['team_b_id'] as int,
        oversLimit: (map['overs_limit'] as int?) ?? 20,
        venue: (map['venue'] as String?) ?? '',
        scheduledAt: DateTime.fromMillisecondsSinceEpoch(
            (map['scheduled_at'] as int?) ?? 0),
        status: MatchStatusX.fromString(map['status'] as String?),
        tossWinnerTeamId: map['toss_winner_team_id'] as int?,
        tossDecision: map['toss_decision'] == null
            ? null
            : TossDecisionX.fromString(map['toss_decision'] as String?),
        battingFirstTeamId: map['batting_first_team_id'] as int?,
        winnerTeamId: map['winner_team_id'] as int?,
        resultSummary: (map['result_summary'] as String?) ?? '',
        motmPlayerId: map['motm_player_id'] as int?,
        isSample: ((map['is_sample'] as int?) ?? 0) == 1,
        createdAt: (map['created_at'] as int?) ?? 0,
      );
}

/// One innings of a match. Score counters are kept denormalized for
/// instant lists; the raw ball feed backs scorecards + undo.
class Innings {
  final int? id;
  final int matchId;
  final int inningsNo;
  final int battingTeamId;
  final int bowlingTeamId;
  final int target;
  final int runs;
  final int wickets;
  final int legalBalls;
  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;

  const Innings({
    this.id,
    required this.matchId,
    required this.inningsNo,
    required this.battingTeamId,
    required this.bowlingTeamId,
    this.target = 0,
    this.runs = 0,
    this.wickets = 0,
    this.legalBalls = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.byes = 0,
    this.legByes = 0,
  });

  double get oversValue => legalBalls / 6.0;

  double get runRate => legalBalls == 0 ? 0 : runs / (legalBalls / 6.0);

  int get extras => wides + noBalls + byes + legByes;

  Innings copyWith({
    int? id,
    int? matchId,
    int? inningsNo,
    int? battingTeamId,
    int? bowlingTeamId,
    int? target,
    int? runs,
    int? wickets,
    int? legalBalls,
    int? wides,
    int? noBalls,
    int? byes,
    int? legByes,
  }) {
    return Innings(
      id: id ?? this.id,
      matchId: matchId ?? this.matchId,
      inningsNo: inningsNo ?? this.inningsNo,
      battingTeamId: battingTeamId ?? this.battingTeamId,
      bowlingTeamId: bowlingTeamId ?? this.bowlingTeamId,
      target: target ?? this.target,
      runs: runs ?? this.runs,
      wickets: wickets ?? this.wickets,
      legalBalls: legalBalls ?? this.legalBalls,
      wides: wides ?? this.wides,
      noBalls: noBalls ?? this.noBalls,
      byes: byes ?? this.byes,
      legByes: legByes ?? this.legByes,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'match_id': matchId,
        'innings_no': inningsNo,
        'batting_team_id': battingTeamId,
        'bowling_team_id': bowlingTeamId,
        'target': target,
        'runs': runs,
        'wickets': wickets,
        'legal_balls': legalBalls,
        'wides': wides,
        'no_balls': noBalls,
        'byes': byes,
        'leg_byes': legByes,
      };

  factory Innings.fromMap(Map<String, Object?> map) => Innings(
        id: map['id'] as int?,
        matchId: map['match_id'] as int,
        inningsNo: (map['innings_no'] as int?) ?? 1,
        battingTeamId: map['batting_team_id'] as int,
        bowlingTeamId: map['bowling_team_id'] as int,
        target: (map['target'] as int?) ?? 0,
        runs: (map['runs'] as int?) ?? 0,
        wickets: (map['wickets'] as int?) ?? 0,
        legalBalls: (map['legal_balls'] as int?) ?? 0,
        wides: (map['wides'] as int?) ?? 0,
        noBalls: (map['no_balls'] as int?) ?? 0,
        byes: (map['byes'] as int?) ?? 0,
        legByes: (map['leg_byes'] as int?) ?? 0,
      );
}

/// Extra delivery types.
enum ExtraType { none, wide, noBall, bye, legBye }

extension ExtraTypeX on ExtraType {
  String get label => switch (this) {
        ExtraType.none => 'None',
        ExtraType.wide => 'Wide',
        ExtraType.noBall => 'No ball',
        ExtraType.bye => 'Bye',
        ExtraType.legBye => 'Leg bye',
      };

  static ExtraType fromString(String? raw) {
    for (final type in ExtraType.values) {
      if (type.name == raw) return type;
    }
    return ExtraType.none;
  }
}

enum WicketType {
  bowled,
  caught,
  lbw,
  runOut,
  stumped,
  hitWicket,
  retired,
}

extension WicketTypeX on WicketType {
  String get label => switch (this) {
        WicketType.bowled => 'Bowled',
        WicketType.caught => 'Caught',
        WicketType.lbw => 'LBW',
        WicketType.runOut => 'Run out',
        WicketType.stumped => 'Stumped',
        WicketType.hitWicket => 'Hit wicket',
        WicketType.retired => 'Retired',
      };

  /// Whether the bowler gets credit for this wicket.
  bool get creditedToBowler => switch (this) {
        WicketType.bowled ||
        WicketType.caught ||
        WicketType.lbw ||
        WicketType.stumped ||
        WicketType.hitWicket =>
          true,
        WicketType.runOut || WicketType.retired => false,
      };

  static WicketType fromString(String? raw) {
    for (final type in WicketType.values) {
      if (type.name == raw) return type;
    }
    return WicketType.bowled;
  }
}

/// A single delivery. Striker/non-striker/bowler are snapshotted per ball
/// so undo and scorecards are trivially consistent.
class BallEvent {
  final int? id;
  final int inningsId;
  final int overNo;
  final int ballInOver;
  final int strikerId;
  final int nonStrikerId;
  final int bowlerId;
  final int runsBat;
  final ExtraType extraType;
  final int extraRuns;
  final WicketType? wicketType;
  final int? playerOutId;
  final int createdAt;

  const BallEvent({
    this.id,
    required this.inningsId,
    required this.overNo,
    required this.ballInOver,
    required this.strikerId,
    required this.nonStrikerId,
    required this.bowlerId,
    this.runsBat = 0,
    this.extraType = ExtraType.none,
    this.extraRuns = 0,
    this.wicketType,
    this.playerOutId,
    this.createdAt = 0,
  });

  bool get isLegal => extraType != ExtraType.wide && extraType != ExtraType.noBall;

  /// Total runs the batting side gets from this ball.
  int get totalRuns => runsBat + extraRuns;

  /// Runs charged to the bowler.
  int get runsConceded => switch (extraType) {
        ExtraType.wide => 1 + extraRuns,
        ExtraType.noBall => 1 + runsBat,
        ExtraType.bye || ExtraType.legBye => 0,
        ExtraType.none => runsBat,
      };

  BallEvent copyWith({
    int? id,
    int? inningsId,
    int? overNo,
    int? ballInOver,
    int? strikerId,
    int? nonStrikerId,
    int? bowlerId,
    int? runsBat,
    ExtraType? extraType,
    int? extraRuns,
    WicketType? wicketType,
    int? playerOutId,
    int? createdAt,
  }) {
    return BallEvent(
      id: id ?? this.id,
      inningsId: inningsId ?? this.inningsId,
      overNo: overNo ?? this.overNo,
      ballInOver: ballInOver ?? this.ballInOver,
      strikerId: strikerId ?? this.strikerId,
      nonStrikerId: nonStrikerId ?? this.nonStrikerId,
      bowlerId: bowlerId ?? this.bowlerId,
      runsBat: runsBat ?? this.runsBat,
      extraType: extraType ?? this.extraType,
      extraRuns: extraRuns ?? this.extraRuns,
      wicketType: wicketType ?? this.wicketType,
      playerOutId: playerOutId ?? this.playerOutId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'innings_id': inningsId,
        'over_no': overNo,
        'ball_in_over': ballInOver,
        'striker_id': strikerId,
        'non_striker_id': nonStrikerId,
        'bowler_id': bowlerId,
        'runs_bat': runsBat,
        'extra_type': extraType.name,
        'extra_runs': extraRuns,
        'wicket_type': wicketType?.name,
        'player_out_id': playerOutId,
        'created_at': createdAt,
      };

  factory BallEvent.fromMap(Map<String, Object?> map) => BallEvent(
        id: map['id'] as int?,
        inningsId: map['innings_id'] as int,
        overNo: (map['over_no'] as int?) ?? 0,
        ballInOver: (map['ball_in_over'] as int?) ?? 0,
        strikerId: (map['striker_id'] as int?) ?? 0,
        nonStrikerId: (map['non_striker_id'] as int?) ?? 0,
        bowlerId: (map['bowler_id'] as int?) ?? 0,
        runsBat: (map['runs_bat'] as int?) ?? 0,
        extraType: ExtraTypeX.fromString(map['extra_type'] as String?),
        extraRuns: (map['extra_runs'] as int?) ?? 0,
        wicketType: map['wicket_type'] == null
            ? null
            : WicketTypeX.fromString(map['wicket_type'] as String?),
        playerOutId: map['player_out_id'] as int?,
        createdAt: (map['created_at'] as int?) ?? 0,
      );
}

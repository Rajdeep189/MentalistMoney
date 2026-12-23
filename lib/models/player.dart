import 'package:flutter/material.dart';

enum PlayerRole { batsman, bowler, allRounder, wicketKeeper }

extension PlayerRoleX on PlayerRole {
  String get label => switch (this) {
        PlayerRole.batsman => 'Batsman',
        PlayerRole.bowler => 'Bowler',
        PlayerRole.allRounder => 'All-rounder',
        PlayerRole.wicketKeeper => 'Wicket-keeper',
      };

  String get short => switch (this) {
        PlayerRole.batsman => 'BAT',
        PlayerRole.bowler => 'BOWL',
        PlayerRole.allRounder => 'AR',
        PlayerRole.wicketKeeper => 'WK',
      };

  IconData get icon => switch (this) {
        PlayerRole.batsman => Icons.sports_cricket,
        PlayerRole.bowler => Icons.sports_baseball,
        PlayerRole.allRounder => Icons.all_inclusive,
        PlayerRole.wicketKeeper => Icons.sports_handball,
      };

  static PlayerRole fromString(String? raw) {
    for (final role in PlayerRole.values) {
      if (role.name == raw) return role;
    }
    return PlayerRole.batsman;
  }
}

class Player {
  final int? id;
  final int teamId;
  final String name;
  final PlayerRole role;
  final int jersey;
  final bool isSample;
  final int createdAt;

  const Player({
    this.id,
    required this.teamId,
    required this.name,
    required this.role,
    this.jersey = 0,
    this.isSample = false,
    this.createdAt = 0,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Player copyWith({
    int? id,
    int? teamId,
    String? name,
    PlayerRole? role,
    int? jersey,
    bool? isSample,
    int? createdAt,
  }) {
    return Player(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      name: name ?? this.name,
      role: role ?? this.role,
      jersey: jersey ?? this.jersey,
      isSample: isSample ?? this.isSample,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'team_id': teamId,
        'name': name,
        'role': role.name,
        'jersey': jersey,
        'is_sample': isSample ? 1 : 0,
        'created_at': createdAt,
      };

  factory Player.fromMap(Map<String, Object?> map) => Player(
        id: map['id'] as int?,
        teamId: map['team_id'] as int,
        name: map['name'] as String,
        role: PlayerRoleX.fromString(map['role'] as String?),
        jersey: (map['jersey'] as int?) ?? 0,
        isSample: ((map['is_sample'] as int?) ?? 0) == 1,
        createdAt: (map['created_at'] as int?) ?? 0,
      );
}

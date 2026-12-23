import 'package:flutter/material.dart';

class Team {
  final int? id;
  final String name;
  final String shortCode;
  final int color;
  final bool isSample;
  final int createdAt;

  const Team({
    this.id,
    required this.name,
    required this.shortCode,
    required this.color,
    this.isSample = false,
    this.createdAt = 0,
  });

  Color get teamColor => Color(color);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.length >= 2
          ? parts.first.substring(0, 2).toUpperCase()
          : parts.first.toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Team copyWith({
    int? id,
    String? name,
    String? shortCode,
    int? color,
    bool? isSample,
    int? createdAt,
  }) {
    return Team(
      id: id ?? this.id,
      name: name ?? this.name,
      shortCode: shortCode ?? this.shortCode,
      color: color ?? this.color,
      isSample: isSample ?? this.isSample,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'short_code': shortCode,
        'color': color,
        'is_sample': isSample ? 1 : 0,
        'created_at': createdAt,
      };

  factory Team.fromMap(Map<String, Object?> map) => Team(
        id: map['id'] as int?,
        name: map['name'] as String,
        shortCode: (map['short_code'] as String?) ?? '',
        color: (map['color'] as int?) ?? 0xFF4F6BF5,
        isSample: ((map['is_sample'] as int?) ?? 0) == 1,
        createdAt: (map['created_at'] as int?) ?? 0,
      );
}

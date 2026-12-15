import 'package:flutter/material.dart';

/// A goal-based savings box (e.g. "New Phone", "Japan Trip").
class SavingsBox {
  final int? id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final int iconCode;
  final int tagColor;
  final int? linkedAccountId;

  const SavingsBox({
    this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.iconCode,
    required this.tagColor,
    this.linkedAccountId,
  });

  /// 0.0 .. 1.0 progress toward the target.
  double get progress {
    if (targetAmount <= 0) return 0;
    return (savedAmount / targetAmount).clamp(0.0, 1.0);
  }

  IconData get icon => IconData(iconCode, fontFamily: 'MaterialIcons');

  Color get color => Color(tagColor);

  SavingsBox copyWith({
    int? id,
    String? name,
    double? targetAmount,
    double? savedAmount,
    int? iconCode,
    int? tagColor,
    int? linkedAccountId,
  }) {
    return SavingsBox(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      iconCode: iconCode ?? this.iconCode,
      tagColor: tagColor ?? this.tagColor,
      linkedAccountId: linkedAccountId ?? this.linkedAccountId,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'target_amount': targetAmount,
      'saved_amount': savedAmount,
      'icon_code': iconCode,
      'tag_color': tagColor,
      'linked_account_id': linkedAccountId,
    };
  }

  factory SavingsBox.fromMap(Map<String, Object?> map) {
    return SavingsBox(
      id: map['id'] as int?,
      name: map['name'] as String,
      targetAmount: (map['target_amount'] as num).toDouble(),
      savedAmount: (map['saved_amount'] as num).toDouble(),
      iconCode: map['icon_code'] as int,
      tagColor: map['tag_color'] as int,
      linkedAccountId: map['linked_account_id'] as int?,
    );
  }
}

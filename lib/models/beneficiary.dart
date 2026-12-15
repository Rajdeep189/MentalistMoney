import 'package:flutter/material.dart';

/// A saved payee for quick transfers.
class Beneficiary {
  final int? id;
  final String name;
  final String upiId;
  final String accountNumber;
  final String ifsc;
  final int avatarColor;

  const Beneficiary({
    this.id,
    required this.name,
    this.upiId = '',
    this.accountNumber = '',
    this.ifsc = '',
    required this.avatarColor,
  });

  /// First letter for the avatar disc.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Color get color => Color(avatarColor);

  Beneficiary copyWith({
    int? id,
    String? name,
    String? upiId,
    String? accountNumber,
    String? ifsc,
    int? avatarColor,
  }) {
    return Beneficiary(
      id: id ?? this.id,
      name: name ?? this.name,
      upiId: upiId ?? this.upiId,
      accountNumber: accountNumber ?? this.accountNumber,
      ifsc: ifsc ?? this.ifsc,
      avatarColor: avatarColor ?? this.avatarColor,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'upi_id': upiId,
      'account_number': accountNumber,
      'ifsc': ifsc,
      'avatar_color': avatarColor,
    };
  }

  factory Beneficiary.fromMap(Map<String, Object?> map) {
    return Beneficiary(
      id: map['id'] as int?,
      name: map['name'] as String,
      upiId: (map['upi_id'] as String?) ?? '',
      accountNumber: (map['account_number'] as String?) ?? '',
      ifsc: (map['ifsc'] as String?) ?? '',
      avatarColor: map['avatar_color'] as int,
    );
  }
}

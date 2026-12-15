/// Fixed vs Recurring deposit.
enum DepositType { fd, rd }

extension DepositTypeX on DepositType {
  String get label => switch (this) {
        DepositType.fd => 'FD',
        DepositType.rd => 'RD',
      };

  String get fullLabel => switch (this) {
        DepositType.fd => 'Fixed Deposit',
        DepositType.rd => 'Recurring Deposit',
      };

  static DepositType fromString(String raw) {
    for (final type in DepositType.values) {
      if (type.name == raw) return type;
    }
    return DepositType.fd;
  }
}

/// A fixed / recurring deposit plan with simple-interest maturity math.
class DepositPlan {
  final int? id;
  final DepositType type;
  final double principal;
  final double rate;
  final int tenureMonths;
  final DateTime startDate;
  final int linkedAccountId;
  final int installmentsPaid;

  const DepositPlan({
    this.id,
    required this.type,
    required this.principal,
    required this.rate,
    required this.tenureMonths,
    required this.startDate,
    required this.linkedAccountId,
    required this.installmentsPaid,
  });

  /// Maturity date = start + tenure months.
  DateTime get maturityDate {
    var year = startDate.year + (startDate.month - 1 + tenureMonths) ~/ 12;
    var month = (startDate.month - 1 + tenureMonths) % 12 + 1;
    final day = startDate.day.clamp(1, 28);
    return DateTime(year, month, day);
  }

  /// Simple-interest maturity value.
  double get maturityValue {
    final interest = principal * (rate / 100.0) * (tenureMonths / 12.0);
    return principal + interest;
  }

  double get interestEarned => maturityValue - principal;

  DepositPlan copyWith({
    int? id,
    DepositType? type,
    double? principal,
    double? rate,
    int? tenureMonths,
    DateTime? startDate,
    int? linkedAccountId,
    int? installmentsPaid,
  }) {
    return DepositPlan(
      id: id ?? this.id,
      type: type ?? this.type,
      principal: principal ?? this.principal,
      rate: rate ?? this.rate,
      tenureMonths: tenureMonths ?? this.tenureMonths,
      startDate: startDate ?? this.startDate,
      linkedAccountId: linkedAccountId ?? this.linkedAccountId,
      installmentsPaid: installmentsPaid ?? this.installmentsPaid,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'type': type.name,
      'principal': principal,
      'rate': rate,
      'tenure_months': tenureMonths,
      'start_date': startDate.millisecondsSinceEpoch,
      'linked_account_id': linkedAccountId,
      'installments_paid': installmentsPaid,
    };
  }

  factory DepositPlan.fromMap(Map<String, Object?> map) {
    return DepositPlan(
      id: map['id'] as int?,
      type: DepositTypeX.fromString(map['type'] as String),
      principal: (map['principal'] as num).toDouble(),
      rate: (map['rate'] as num).toDouble(),
      tenureMonths: map['tenure_months'] as int,
      startDate: DateTime.fromMillisecondsSinceEpoch(map['start_date'] as int),
      linkedAccountId: map['linked_account_id'] as int,
      installmentsPaid: map['installments_paid'] as int,
    );
  }
}

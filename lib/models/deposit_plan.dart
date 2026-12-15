class DepositPlan {
  const DepositPlan({
    required this.id,
    required this.accountId,
    required this.type,
    required this.principalMinor,
    required this.interestRate,
    required this.maturityDate,
    this.tenureMonths = 0,
    this.startDate = '',
    this.installmentsPaid = 0,
  });

  final String id;
  final String accountId;
  final String type;
  /// Principal in integer minor currency units.
  final int principalMinor;
  final double interestRate;
  final String maturityDate;
  final int tenureMonths;
  final String startDate;
  final int installmentsPaid;

  Map<String, Object?> toMap() => {
        'id': id,
        'account_id': accountId,
        'type': type,
        'principal_minor': principalMinor,
        'principal': principalMinor,
        'interest_rate': interestRate,
        'rate': interestRate,
        'maturity_date': maturityDate,
        'tenure_months': tenureMonths,
        'start_date': startDate,
        'installments_paid': installmentsPaid,
      };

  factory DepositPlan.fromMap(Map<String, Object?> map) => DepositPlan(
        id: map['id'] as String,
        accountId: map['account_id'] as String? ?? '',
        type: map['type'] as String? ?? 'FD',
        principalMinor: (map['principal_minor'] as num?)?.toInt() ??
            (map['principal'] as num?)?.toInt() ??
            0,
        interestRate: ((map['interest_rate'] ?? map['rate']) as num?)?.toDouble() ?? 0,
        maturityDate: map['maturity_date'] as String? ?? '',
        tenureMonths: (map['tenure_months'] as num?)?.toInt() ?? 0,
        startDate: map['start_date'] as String? ?? '',
        installmentsPaid: (map['installments_paid'] as num?)?.toInt() ?? 0,
      );

  DepositPlan copyWith({
    String? id,
    String? accountId,
    String? type,
    int? principalMinor,
    double? interestRate,
    String? maturityDate,
    int? tenureMonths,
    String? startDate,
    int? installmentsPaid,
  }) => DepositPlan(
        id: id ?? this.id,
        accountId: accountId ?? this.accountId,
        type: type ?? this.type,
        principalMinor: principalMinor ?? this.principalMinor,
        interestRate: interestRate ?? this.interestRate,
        maturityDate: maturityDate ?? this.maturityDate,
        tenureMonths: tenureMonths ?? this.tenureMonths,
        startDate: startDate ?? this.startDate,
        installmentsPaid: installmentsPaid ?? this.installmentsPaid,
      );
}

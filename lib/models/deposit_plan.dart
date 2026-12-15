class DepositPlan {
  const DepositPlan({required this.id, required this.accountId, required this.type, required this.principalMinor, required this.interestRate, required this.maturityDate});
  final String id;
  final String accountId;
  final String type;
  final int principalMinor;
  final double interestRate;
  final String maturityDate;
  Map<String, Object?> toMap() => {
    'id': id,
    'account_id': accountId,
    'type': type,
    'principal_minor': principalMinor,
    'interest_rate': interestRate,
    'maturity_date': maturityDate,
  };
  factory DepositPlan.fromMap(Map<String, Object?> map) => DepositPlan(
    id: map['id'] as String,
    accountId: map['account_id'] as String,
    type: map['type'] as String,
    principalMinor: map['principal_minor'] as int,
    interestRate: (map['interest_rate'] as num).toDouble(),
    maturityDate: map['maturity_date'] as String,
  );
  DepositPlan copyWith({String? id, String? accountId, String? type, int? principalMinor, double? interestRate, String? maturityDate}) => DepositPlan(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    type: type ?? this.type,
    principalMinor: principalMinor ?? this.principalMinor,
    interestRate: interestRate ?? this.interestRate,
    maturityDate: maturityDate ?? this.maturityDate,
  );
}

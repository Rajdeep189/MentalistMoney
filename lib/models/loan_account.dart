class LoanAccount {
  const LoanAccount({required this.id, required this.accountId, required this.name, required this.principalMinor, required this.outstandingMinor, required this.interestRate});
  final String id;
  final String accountId;
  final String name;
  final int principalMinor;
  final int outstandingMinor;
  final double interestRate;
  Map<String, Object?> toMap() => {
    'id': id,
    'account_id': accountId,
    'name': name,
    'principal_minor': principalMinor,
    'outstanding_minor': outstandingMinor,
    'interest_rate': interestRate,
  };
  factory LoanAccount.fromMap(Map<String, Object?> map) => LoanAccount(
    id: map['id'] as String,
    accountId: map['account_id'] as String,
    name: map['name'] as String,
    principalMinor: map['principal_minor'] as int,
    outstandingMinor: map['outstanding_minor'] as int,
    interestRate: (map['interest_rate'] as num).toDouble(),
  );
  LoanAccount copyWith({String? id, String? accountId, String? name, int? principalMinor, int? outstandingMinor, double? interestRate}) => LoanAccount(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    name: name ?? this.name,
    principalMinor: principalMinor ?? this.principalMinor,
    outstandingMinor: outstandingMinor ?? this.outstandingMinor,
    interestRate: interestRate ?? this.interestRate,
  );
}

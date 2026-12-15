class Beneficiary {
  const Beneficiary({required this.id, required this.name, required this.accountNumber, required this.bankName, required this.routingCode});
  final String id;
  final String name;
  final String accountNumber;
  final String bankName;
  final String routingCode;
  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'account_number': accountNumber,
    'bank_name': bankName,
    'routing_code': routingCode,
  };
  factory Beneficiary.fromMap(Map<String, Object?> map) => Beneficiary(
    id: map['id'] as String,
    name: map['name'] as String,
    accountNumber: map['account_number'] as String,
    bankName: map['bank_name'] as String,
    routingCode: map['routing_code'] as String,
  );
  Beneficiary copyWith({String? id, String? name, String? accountNumber, String? bankName, String? routingCode}) => Beneficiary(
    id: id ?? this.id,
    name: name ?? this.name,
    accountNumber: accountNumber ?? this.accountNumber,
    bankName: bankName ?? this.bankName,
    routingCode: routingCode ?? this.routingCode,
  );
}

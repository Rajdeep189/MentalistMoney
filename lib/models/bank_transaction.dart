class BankTransaction {
  const BankTransaction({required this.id, required this.accountId, required this.description, required this.amountMinor, required this.type, required this.createdAt});
  final String id;
  final String accountId;
  final String description;
  final int amountMinor;
  final String type;
  final String createdAt;
  Map<String, Object?> toMap() => {
    'id': id,
    'account_id': accountId,
    'description': description,
    'amount_minor': amountMinor,
    'type': type,
    'created_at': createdAt,
  };
  factory BankTransaction.fromMap(Map<String, Object?> map) => BankTransaction(
    id: map['id'] as String,
    accountId: map['account_id'] as String,
    description: map['description'] as String,
    amountMinor: map['amount_minor'] as int,
    type: map['type'] as String,
    createdAt: map['created_at'] as String,
  );
  BankTransaction copyWith({String? id, String? accountId, String? description, int? amountMinor, String? type, String? createdAt}) => BankTransaction(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    description: description ?? this.description,
    amountMinor: amountMinor ?? this.amountMinor,
    type: type ?? this.type,
    createdAt: createdAt ?? this.createdAt,
  );
}

class BankAccount {
  const BankAccount({required this.id, required this.name, required this.accountNumber, required this.currency, required this.balanceMinor, this.type = 'Savings', this.ifsc = ''});
  final String id;
  final String name;
  final String accountNumber;
  final String currency;
  final int balanceMinor;
  final String type;
  final String ifsc;
  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'account_number': accountNumber,
    'currency': currency,
    'balance_minor': balanceMinor,
    'type': type,
    'ifsc': ifsc,
  };
  factory BankAccount.fromMap(Map<String, Object?> map) => BankAccount(
    id: map['id'] as String,
    name: map['name'] as String,
    accountNumber: map['account_number'] as String,
    currency: map['currency'] as String,
    balanceMinor: map['balance_minor'] as int,
    type: map['type'] as String? ?? 'Savings',
    ifsc: map['ifsc'] as String? ?? '',
  );
  BankAccount copyWith({String? id, String? name, String? accountNumber, String? currency, int? balanceMinor, String? type, String? ifsc}) => BankAccount(
    id: id ?? this.id,
    name: name ?? this.name,
    accountNumber: accountNumber ?? this.accountNumber,
    currency: currency ?? this.currency,
    balanceMinor: balanceMinor ?? this.balanceMinor,
    type: type ?? this.type,
    ifsc: ifsc ?? this.ifsc,
  );
}

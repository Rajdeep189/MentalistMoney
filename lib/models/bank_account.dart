/// A bank account held in the simulator (Savings / Current / Salary / Wallet).
enum AccountType { savings, current, salary, wallet }

extension AccountTypeX on AccountType {
  String get label => switch (this) {
        AccountType.savings => 'Savings',
        AccountType.current => 'Current',
        AccountType.salary => 'Salary',
        AccountType.wallet => 'Wallet',
      };

  static AccountType fromString(String raw) {
    for (final type in AccountType.values) {
      if (type.name == raw) return type;
    }
    return AccountType.savings;
  }
}

class BankAccount {
  final int? id;
  final String name;
  final AccountType type;
  final double balance;
  final String accountNumber;
  final String ifsc;
  final int tagColor;
  final bool isPrimary;

  const BankAccount({
    this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.accountNumber,
    this.ifsc = '',
    this.tagColor = 0xFF2F74FF,
    this.isPrimary = false,
  });

  BankAccount copyWith({
    int? id,
    String? name,
    AccountType? type,
    double? balance,
    String? accountNumber,
    String? ifsc,
    int? tagColor,
    bool? isPrimary,
  }) {
    return BankAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      accountNumber: accountNumber ?? this.accountNumber,
      ifsc: ifsc ?? this.ifsc,
      tagColor: tagColor ?? this.tagColor,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'balance': balance,
      'account_number': accountNumber,
      'ifsc': ifsc,
      'tag_color': tagColor,
      'is_primary': isPrimary ? 1 : 0,
    };
  }

  factory BankAccount.fromMap(Map<String, Object?> map) {
    return BankAccount(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: AccountTypeX.fromString(map['type'] as String),
      balance: (map['balance'] as num).toDouble(),
      accountNumber: map['account_number'] as String,
      ifsc: (map['ifsc'] as String?) ?? '',
      tagColor: map['tag_color'] as int,
      isPrimary: (map['is_primary'] as int) == 1,
    );
  }
}

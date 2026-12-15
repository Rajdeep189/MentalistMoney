class BankAccount {
  const BankAccount({
    required this.id,
    required this.name,
    required this.accountNumber,
    required this.currency,
    required this.balanceMinor,
    this.type = 'Savings',
    this.ifsc = '',
    this.tagColor = 0xFF2F74FF,
    this.isPrimary = false,
  });

  final String id;
  final String name;
  final String accountNumber;
  final String currency;
  /// Balance in integer minor units to keep money arithmetic exact.
  final int balanceMinor;
  final String type;
  final String ifsc;
  final int tagColor;
  final bool isPrimary;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'account_number': accountNumber,
        'currency': currency,
        'balance_minor': balanceMinor,
        'balance': balanceMinor,
        'type': type,
        'ifsc': ifsc,
        'tag_color': tagColor,
        'is_primary': isPrimary ? 1 : 0,
      };

  factory BankAccount.fromMap(Map<String, Object?> map) => BankAccount(
        id: map['id'] as String,
        name: map['name'] as String,
        accountNumber: map['account_number'] as String? ?? '',
        currency: map['currency'] as String? ?? 'INR',
        balanceMinor: (map['balance_minor'] as num?)?.toInt() ?? 0,
        type: map['type'] as String? ?? 'Savings',
        ifsc: map['ifsc'] as String? ?? '',
        tagColor: (map['tag_color'] as num?)?.toInt() ?? 0xFF2F74FF,
        isPrimary: (map['is_primary'] as num?)?.toInt() == 1,
      );

  BankAccount copyWith({
    String? id,
    String? name,
    String? accountNumber,
    String? currency,
    int? balanceMinor,
    String? type,
    String? ifsc,
    int? tagColor,
    bool? isPrimary,
  }) => BankAccount(
        id: id ?? this.id,
        name: name ?? this.name,
        accountNumber: accountNumber ?? this.accountNumber,
        currency: currency ?? this.currency,
        balanceMinor: balanceMinor ?? this.balanceMinor,
        type: type ?? this.type,
        ifsc: ifsc ?? this.ifsc,
        tagColor: tagColor ?? this.tagColor,
        isPrimary: isPrimary ?? this.isPrimary,
      );
}

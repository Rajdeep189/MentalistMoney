class Beneficiary {
  const Beneficiary({
    required this.id,
    required this.name,
    this.accountNumber = '',
    this.bankName = '',
    this.routingCode = '',
    this.upiId = '',
    this.avatarColor = 0xFF2F74FF,
  });

  final String id;
  final String name;
  final String accountNumber;
  final String bankName;
  final String routingCode;
  final String upiId;
  final int avatarColor;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'account_number': accountNumber,
        'bank_name': bankName,
        'routing_code': routingCode,
        'upi_id': upiId,
        'avatar_color': avatarColor,
      };

  factory Beneficiary.fromMap(Map<String, Object?> map) => Beneficiary(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        accountNumber: map['account_number'] as String? ?? '',
        bankName: map['bank_name'] as String? ?? '',
        routingCode: map['routing_code'] as String? ?? '',
        upiId: map['upi_id'] as String? ?? '',
        avatarColor: (map['avatar_color'] as num?)?.toInt() ?? 0xFF2F74FF,
      );

  Beneficiary copyWith({
    String? id,
    String? name,
    String? accountNumber,
    String? bankName,
    String? routingCode,
    String? upiId,
    int? avatarColor,
  }) => Beneficiary(
        id: id ?? this.id,
        name: name ?? this.name,
        accountNumber: accountNumber ?? this.accountNumber,
        bankName: bankName ?? this.bankName,
        routingCode: routingCode ?? this.routingCode,
        upiId: upiId ?? this.upiId,
        avatarColor: avatarColor ?? this.avatarColor,
      );
}

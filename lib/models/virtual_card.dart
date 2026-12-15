class VirtualCard {
  const VirtualCard({
    required this.id,
    required this.accountId,
    required this.label,
    required this.lastFour,
    required this.status,
    this.cardNumber = '',
    this.cardholderName = 'CARDHOLDER',
    this.expiryMonth = 1,
    this.expiryYear = 2030,
    this.cvv = '000',
    this.network = 'Visa',
    this.cardType = 'Debit',
    this.finish = 'Metallic Obsidian',
    this.frozen = false,
    this.onlineLimitMinor = 5000000,
    this.tapLimitMinor = 1000000,
    this.atmLimitMinor = 2000000,
    this.internationalEnabled = false,
    this.creditLimitMinor = 0,
    this.usedBalanceMinor = 0,
    this.pin = '1234',
  });
  final String id, accountId, label, lastFour, status;
  final String cardNumber, cardholderName, cvv, network, cardType, finish, pin;
  final int expiryMonth, expiryYear, onlineLimitMinor, tapLimitMinor, atmLimitMinor;
  final bool frozen, internationalEnabled;
  final int creditLimitMinor, usedBalanceMinor;
  bool get isCredit => cardType == 'Credit';
  int get availableLimitMinor => (creditLimitMinor - usedBalanceMinor).clamp(0, creditLimitMinor).toInt();
  String get expiry => '${expiryMonth.toString().padLeft(2, '0')}/${(expiryYear % 100).toString().padLeft(2, '0')}';

  Map<String, Object?> toMap() => {
    'id': id,
    'account_id': accountId,
    'label': label,
    'last_four': lastFour,
    'status': frozen ? 'frozen' : 'active',
    'card_number': cardNumber,
    'cardholder_name': cardholderName,
    'expiry_month': expiryMonth,
    'expiry_year': expiryYear,
    'cvv': cvv,
    'network': network,
    'card_type': cardType,
    'finish': finish,
    'frozen': frozen ? 1 : 0,
    'online_limit_minor': onlineLimitMinor,
    'tap_limit_minor': tapLimitMinor,
    'atm_limit_minor': atmLimitMinor,
    'international_enabled': internationalEnabled ? 1 : 0,
    'credit_limit_minor': creditLimitMinor,
    'used_balance_minor': usedBalanceMinor,
    'pin': pin,
  };

  factory VirtualCard.fromMap(Map<String, Object?> map) {
    final status = map['status'] as String? ?? 'active';
    return VirtualCard(
      id: map['id'] as String,
      accountId: map['account_id'] as String,
      label: map['label'] as String,
      lastFour: map['last_four'] as String,
      status: status,
      cardNumber: map['card_number'] as String? ?? '',
      cardholderName: map['cardholder_name'] as String? ?? 'CARDHOLDER',
      expiryMonth: map['expiry_month'] as int? ?? 1,
      expiryYear: map['expiry_year'] as int? ?? 2030,
      cvv: map['cvv'] as String? ?? '000',
      network: map['network'] as String? ?? 'Visa',
      cardType: map['card_type'] as String? ?? 'Debit',
      finish: map['finish'] as String? ?? 'Metallic Obsidian',
      frozen: (map['frozen'] as int? ?? (status == 'frozen' ? 1 : 0)) == 1,
      onlineLimitMinor: map['online_limit_minor'] as int? ?? 5000000,
      tapLimitMinor: map['tap_limit_minor'] as int? ?? 1000000,
      atmLimitMinor: map['atm_limit_minor'] as int? ?? 2000000,
      internationalEnabled: (map['international_enabled'] as int? ?? 0) == 1,
      creditLimitMinor: map['credit_limit_minor'] as int? ?? 0,
      usedBalanceMinor: map['used_balance_minor'] as int? ?? 0,
      pin: map['pin'] as String? ?? '1234',
    );
  }

  VirtualCard copyWith({String? id, String? accountId, String? label, String? lastFour, String? status, String? cardNumber, String? cardholderName, int? expiryMonth, int? expiryYear, String? cvv, String? network, String? cardType, String? finish, bool? frozen, int? onlineLimitMinor, int? tapLimitMinor, int? atmLimitMinor, bool? internationalEnabled, int? creditLimitMinor, int? usedBalanceMinor, String? pin}) => VirtualCard(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    label: label ?? this.label,
    lastFour: lastFour ?? this.lastFour,
    status: status ?? this.status,
    cardNumber: cardNumber ?? this.cardNumber,
    cardholderName: cardholderName ?? this.cardholderName,
    expiryMonth: expiryMonth ?? this.expiryMonth,
    expiryYear: expiryYear ?? this.expiryYear,
    cvv: cvv ?? this.cvv,
    network: network ?? this.network,
    cardType: cardType ?? this.cardType,
    finish: finish ?? this.finish,
    frozen: frozen ?? this.frozen,
    onlineLimitMinor: onlineLimitMinor ?? this.onlineLimitMinor,
    tapLimitMinor: tapLimitMinor ?? this.tapLimitMinor,
    atmLimitMinor: atmLimitMinor ?? this.atmLimitMinor,
    internationalEnabled: internationalEnabled ?? this.internationalEnabled,
    creditLimitMinor: creditLimitMinor ?? this.creditLimitMinor,
    usedBalanceMinor: usedBalanceMinor ?? this.usedBalanceMinor,
    pin: pin ?? this.pin,
  );
}

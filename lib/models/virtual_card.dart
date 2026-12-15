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

  final String id;
  final String accountId;
  final String label;
  final String lastFour;
  final String status;
  final String cardNumber;
  final String cardholderName;
  final int expiryMonth;
  final int expiryYear;
  final String cvv;
  final String network;
  final String cardType;
  final String finish;
  final bool frozen;
  final int onlineLimitMinor;
  final int tapLimitMinor;
  final int atmLimitMinor;
  final bool internationalEnabled;
  final int creditLimitMinor;
  final int usedBalanceMinor;
  final String pin;

  bool get isCredit => cardType == 'Credit';
  int get availableLimitMinor =>
      (creditLimitMinor - usedBalanceMinor).clamp(0, creditLimitMinor).toInt();
  String get expiry =>
      '${expiryMonth.toString().padLeft(2, '0')}/${(expiryYear % 100).toString().padLeft(2, '0')}';

  Map<String, Object?> toMap() => {
        'id': id,
        'account_id': accountId,
        'linked_account_id': accountId,
        'label': label,
        'last_four': lastFour,
        'status': frozen ? 'frozen' : 'active',
        'card_number': cardNumber,
        'holder_name': cardholderName,
        'cardholder_name': cardholderName,
        'expiry': expiry,
        'expiry_month': expiryMonth,
        'expiry_year': expiryYear,
        'cvv': cvv,
        'network': network,
        'card_type': cardType,
        'finish': finish,
        'style_preset': finish,
        'frozen': frozen ? 1 : 0,
        'is_frozen': frozen ? 1 : 0,
        'online_limit_minor': onlineLimitMinor,
        'monthly_limit': onlineLimitMinor,
        'tap_limit_minor': tapLimitMinor,
        'wifi_limit': tapLimitMinor,
        'atm_limit_minor': atmLimitMinor,
        'international_enabled': internationalEnabled ? 1 : 0,
        'credit_limit_minor': creditLimitMinor,
        'overall_limit': creditLimitMinor,
        'used_balance_minor': usedBalanceMinor,
        'balance_or_used': usedBalanceMinor,
        'pin': pin,
      };

  factory VirtualCard.fromMap(Map<String, Object?> map) {
    final status = map['status'] as String? ?? 'active';
    final frozen = (map['frozen'] as num?)?.toInt() == 1 ||
        (map['is_frozen'] as num?)?.toInt() == 1 ||
        status == 'frozen';
    final number = map['card_number'] as String? ?? '';
    final lastFour = map['last_four'] as String? ??
        (number.length >= 4 ? number.substring(number.length - 4) : '0000');
    final expiry = map['expiry'] as String? ?? '';
    final expiryParts = expiry.split('/');
    return VirtualCard(
      id: map['id'] as String,
      accountId: map['account_id'] as String? ??
          map['linked_account_id'] as String? ??
          '',
      label: map['label'] as String? ?? 'Virtual card',
      lastFour: lastFour,
      status: frozen ? 'frozen' : status,
      cardNumber: number,
      cardholderName: map['cardholder_name'] as String? ??
          map['holder_name'] as String? ??
          'CARDHOLDER',
      expiryMonth: (map['expiry_month'] as num?)?.toInt() ??
          (expiryParts.isNotEmpty ? int.tryParse(expiryParts[0]) : null) ??
          1,
      expiryYear: (map['expiry_year'] as num?)?.toInt() ??
          (expiryParts.length > 1 ? int.tryParse(expiryParts[1]) : null) ??
          2030,
      cvv: map['cvv'] as String? ?? '000',
      network: map['network'] as String? ?? 'Visa',
      cardType: map['card_type'] as String? ?? 'Debit',
      finish: map['finish'] as String? ??
          map['style_preset'] as String? ??
          'Metallic Obsidian',
      frozen: frozen,
      onlineLimitMinor: (map['online_limit_minor'] as num?)?.toInt() ??
          (map['monthly_limit'] as num?)?.toInt() ??
          5000000,
      tapLimitMinor: (map['tap_limit_minor'] as num?)?.toInt() ??
          (map['wifi_limit'] as num?)?.toInt() ??
          1000000,
      atmLimitMinor: (map['atm_limit_minor'] as num?)?.toInt() ?? 2000000,
      internationalEnabled:
          (map['international_enabled'] as num?)?.toInt() == 1,
      creditLimitMinor: (map['credit_limit_minor'] as num?)?.toInt() ??
          (map['overall_limit'] as num?)?.toInt() ??
          0,
      usedBalanceMinor: (map['used_balance_minor'] as num?)?.toInt() ??
          (map['balance_or_used'] as num?)?.toInt() ??
          0,
      pin: map['pin'] as String? ?? '1234',
    );
  }

  VirtualCard copyWith({
    String? id,
    String? accountId,
    String? label,
    String? lastFour,
    String? status,
    String? cardNumber,
    String? cardholderName,
    int? expiryMonth,
    int? expiryYear,
    String? cvv,
    String? network,
    String? cardType,
    String? finish,
    bool? frozen,
    int? onlineLimitMinor,
    int? tapLimitMinor,
    int? atmLimitMinor,
    bool? internationalEnabled,
    int? creditLimitMinor,
    int? usedBalanceMinor,
    String? pin,
  }) => VirtualCard(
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

/// Card network printed on the card face.
enum CardNetwork { visa, mastercard, rupay }

extension CardNetworkX on CardNetwork {
  String get label => switch (this) {
        CardNetwork.visa => 'VISA',
        CardNetwork.mastercard => 'Mastercard',
        CardNetwork.rupay => 'RuPay',
      };

  static CardNetwork fromString(String raw) {
    for (final network in CardNetwork.values) {
      if (network.name == raw) return network;
    }
    return CardNetwork.visa;
  }
}

/// Debit vs Credit.
enum CardType { debit, credit }

extension CardTypeX on CardType {
  String get label => switch (this) {
        CardType.debit => 'Debit',
        CardType.credit => 'Credit',
      };

  static CardType fromString(String raw) {
    for (final type in CardType.values) {
      if (type.name == raw) return type;
    }
    return CardType.debit;
  }
}

/// A virtual payment card linked to an account.
class VirtualCard {
  final int? id;
  final int linkedAccountId;
  final String holderName;
  final String cardNumber;
  final String expiry;
  final String cvv;
  final CardNetwork network;
  final CardType cardType;

  /// For debit cards: available balance. For credit cards: amount used.
  final double balanceOrUsed;
  final double monthlyLimit;
  final double overallLimit;
  final double wifiLimit;
  final double atmLimit;
  final String pin;
  final bool isFrozen;

  /// Visual style preset index (gradient family on the card face).
  final int stylePreset;

  const VirtualCard({
    this.id,
    required this.linkedAccountId,
    required this.holderName,
    required this.cardNumber,
    required this.expiry,
    required this.cvv,
    required this.network,
    required this.cardType,
    required this.balanceOrUsed,
    required this.monthlyLimit,
    required this.overallLimit,
    required this.wifiLimit,
    required this.atmLimit,
    this.pin = '',
    this.isFrozen = false,
    this.stylePreset = 0,
  });

  /// Last 4 digits, e.g. "0000".
  String get last4 =>
      cardNumber.length >= 4 ? cardNumber.substring(cardNumber.length - 4) : cardNumber;

  /// Masked display, e.g. "•••• 0000".
  String get masked => '•••• $last4';

  /// "1234 5678 9000 0000" grouped in fours.
  String get groupedNumber {
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i += 4) {
      if (i > 0) buffer.write(' ');
      buffer.write(digits.substring(i, (i + 4).clamp(0, digits.length)));
    }
    return buffer.toString();
  }

  VirtualCard copyWith({
    int? id,
    int? linkedAccountId,
    String? holderName,
    String? cardNumber,
    String? expiry,
    String? cvv,
    CardNetwork? network,
    CardType? cardType,
    double? balanceOrUsed,
    double? monthlyLimit,
    double? overallLimit,
    double? wifiLimit,
    double? atmLimit,
    String? pin,
    bool? isFrozen,
    int? stylePreset,
  }) {
    return VirtualCard(
      id: id ?? this.id,
      linkedAccountId: linkedAccountId ?? this.linkedAccountId,
      holderName: holderName ?? this.holderName,
      cardNumber: cardNumber ?? this.cardNumber,
      expiry: expiry ?? this.expiry,
      cvv: cvv ?? this.cvv,
      network: network ?? this.network,
      cardType: cardType ?? this.cardType,
      balanceOrUsed: balanceOrUsed ?? this.balanceOrUsed,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      overallLimit: overallLimit ?? this.overallLimit,
      wifiLimit: wifiLimit ?? this.wifiLimit,
      atmLimit: atmLimit ?? this.atmLimit,
      pin: pin ?? this.pin,
      isFrozen: isFrozen ?? this.isFrozen,
      stylePreset: stylePreset ?? this.stylePreset,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'linked_account_id': linkedAccountId,
      'holder_name': holderName,
      'card_number': cardNumber,
      'expiry': expiry,
      'cvv': cvv,
      'network': network.name,
      'card_type': cardType.name,
      'balance_or_used': balanceOrUsed,
      'monthly_limit': monthlyLimit,
      'overall_limit': overallLimit,
      'wifi_limit': wifiLimit,
      'atm_limit': atmLimit,
      'pin': pin,
      'is_frozen': isFrozen ? 1 : 0,
      'style_preset': stylePreset,
    };
  }

  factory VirtualCard.fromMap(Map<String, Object?> map) {
    return VirtualCard(
      id: map['id'] as int?,
      linkedAccountId: map['linked_account_id'] as int,
      holderName: map['holder_name'] as String,
      cardNumber: map['card_number'] as String,
      expiry: map['expiry'] as String,
      cvv: map['cvv'] as String,
      network: CardNetworkX.fromString(map['network'] as String),
      cardType: CardTypeX.fromString(map['card_type'] as String),
      balanceOrUsed: (map['balance_or_used'] as num).toDouble(),
      monthlyLimit: (map['monthly_limit'] as num).toDouble(),
      overallLimit: (map['overall_limit'] as num).toDouble(),
      wifiLimit: (map['wifi_limit'] as num).toDouble(),
      atmLimit: (map['atm_limit'] as num).toDouble(),
      pin: (map['pin'] as String?) ?? '',
      isFrozen: (map['is_frozen'] as int) == 1,
      stylePreset: map['style_preset'] as int,
    );
  }
}

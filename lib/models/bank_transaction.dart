class BankTransaction {
  const BankTransaction({
    required this.id,
    required this.accountId,
    required String description,
    required this.amountMinor,
    required this.type,
    required this.createdAt,
    this.utrId = '',
    String? cardId,
    String? title,
    this.subtitle = '',
    this.category = 'Other',
    bool? isCredit,
    String? timestamp,
    this.paymentMethod = 'Demo',
    this.status = 'Completed',
    this.note = '',
  })  : cardId = cardId,
        title = title ?? description,
        isCredit = isCredit ?? type == 'credit',
        timestamp = timestamp ?? createdAt;

  final String id;
  final String utrId;
  final String accountId;
  final String? cardId;
  final String title;
  final String subtitle;
  final String category;
  /// Amount in integer minor units.
  final int amountMinor;
  final bool isCredit;
  final String createdAt;
  final String timestamp;
  final String paymentMethod;
  final String status;
  final String note;
  final String type;

  Map<String, Object?> toMap() => {
        'id': id,
        'utr_id': utrId,
        'account_id': accountId,
        'card_id': cardId,
        'description': description,
        'title': title,
        'subtitle': subtitle,
        'category': category,
        'amount_minor': amountMinor,
        'amount': amountMinor,
        'is_credit': isCredit ? 1 : 0,
        'type': type,
        'created_at': createdAt,
        'timestamp': timestamp,
        'payment_method': paymentMethod,
        'status': status,
        'note': note,
      };

  /// Legacy display field remains available to the current simulator screens.
  String get description => title;

  factory BankTransaction.fromMap(Map<String, Object?> map) {
    final type = map['type'] as String? ??
        ((map['is_credit'] as num?)?.toInt() == 1 ? 'credit' : 'debit');
    final createdAt = map['created_at'] as String? ??
        map['timestamp'] as String? ??
        DateTime.fromMillisecondsSinceEpoch(0).toIso8601String();
    final title = map['title'] as String? ?? map['description'] as String? ?? '';
    return BankTransaction(
      id: map['id'] as String,
      accountId: map['account_id'] as String,
      description: title,
      amountMinor: (map['amount_minor'] as num?)?.toInt() ??
          (map['amount'] as num?)?.toInt() ??
          0,
      type: type,
      createdAt: createdAt,
      utrId: map['utr_id'] as String? ?? '',
      cardId: map['card_id'] as String?,
      title: title,
      subtitle: map['subtitle'] as String? ?? '',
      category: map['category'] as String? ?? 'Other',
      isCredit: (map['is_credit'] as num?)?.toInt() == 1 || type == 'credit',
      timestamp: map['timestamp'] as String? ?? createdAt,
      paymentMethod: map['payment_method'] as String? ?? 'Demo',
      status: map['status'] as String? ?? 'Completed',
      note: map['note'] as String? ?? '',
    );
  }

  BankTransaction copyWith({
    String? id,
    String? utrId,
    String? accountId,
    String? cardId,
    String? title,
    String? subtitle,
    String? category,
    int? amountMinor,
    bool? isCredit,
    String? createdAt,
    String? timestamp,
    String? paymentMethod,
    String? status,
    String? note,
    String? type,
  }) => BankTransaction(
        id: id ?? this.id,
        accountId: accountId ?? this.accountId,
        description: title ?? this.title,
        amountMinor: amountMinor ?? this.amountMinor,
        type: type ?? this.type,
        createdAt: createdAt ?? this.createdAt,
        utrId: utrId ?? this.utrId,
        cardId: cardId ?? this.cardId,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        category: category ?? this.category,
        isCredit: isCredit ?? this.isCredit,
        timestamp: timestamp ?? this.timestamp,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        status: status ?? this.status,
        note: note ?? this.note,
      );
}

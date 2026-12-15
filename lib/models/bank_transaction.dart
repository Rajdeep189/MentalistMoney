/// A single money movement (debit or credit) with a UTR reference.
class BankTransaction {
  final int? id;
  final String utrId;
  final int accountId;
  final int? cardId;
  final String title;
  final String subtitle;
  final String category;
  final double amount;
  final bool isCredit;
  final DateTime timestamp;
  final String paymentMethod;
  final String status;
  final String note;

  const BankTransaction({
    this.id,
    required this.utrId,
    required this.accountId,
    this.cardId,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.amount,
    required this.isCredit,
    required this.timestamp,
    required this.paymentMethod,
    this.status = 'Success',
    this.note = '',
  });

  /// Signed amount: credits positive, debits negative.
  double get signedAmount => isCredit ? amount : -amount;

  BankTransaction copyWith({
    int? id,
    String? utrId,
    int? accountId,
    int? cardId,
    String? title,
    String? subtitle,
    String? category,
    double? amount,
    bool? isCredit,
    DateTime? timestamp,
    String? paymentMethod,
    String? status,
    String? note,
  }) {
    return BankTransaction(
      id: id ?? this.id,
      utrId: utrId ?? this.utrId,
      accountId: accountId ?? this.accountId,
      cardId: cardId ?? this.cardId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      isCredit: isCredit ?? this.isCredit,
      timestamp: timestamp ?? this.timestamp,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'utr_id': utrId,
      'account_id': accountId,
      'card_id': cardId,
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'amount': amount,
      'is_credit': isCredit ? 1 : 0,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'payment_method': paymentMethod,
      'status': status,
      'note': note,
    };
  }

  factory BankTransaction.fromMap(Map<String, Object?> map) {
    return BankTransaction(
      id: map['id'] as int?,
      utrId: map['utr_id'] as String,
      accountId: map['account_id'] as int,
      cardId: map['card_id'] as int?,
      title: map['title'] as String,
      subtitle: (map['subtitle'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Other',
      amount: (map['amount'] as num).toDouble(),
      isCredit: (map['is_credit'] as int) == 1,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      paymentMethod: (map['payment_method'] as String?) ?? 'UPI',
      status: (map['status'] as String?) ?? 'Success',
      note: (map['note'] as String?) ?? '',
    );
  }
}

class DebtItem {
  const DebtItem({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.installmentAmount,
    required this.paidInstallments,
    required this.totalInstallments,
    required this.dueDate,
    required this.frequency,
    this.linkedAccountId,
    this.accentColor = 0xFF2F74FF,
  });

  final String id;
  final String title;
  /// Monetary values are stored as integer minor currency units.
  final int totalAmount;
  final int installmentAmount;
  final int paidInstallments;
  final int totalInstallments;
  final DateTime dueDate;
  final String frequency;
  final String? linkedAccountId;
  final int accentColor;

  int get remainingInstallments =>
      (totalInstallments - paidInstallments).clamp(0, totalInstallments);
  double get progress => totalInstallments <= 0
      ? 0
      : (paidInstallments / totalInstallments).clamp(0, 1).toDouble();

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'total_amount': totalAmount,
        'installment_amount': installmentAmount,
        'paid_installments': paidInstallments,
        'total_installments': totalInstallments,
        'due_date': dueDate.toIso8601String(),
        'frequency': frequency,
        'linked_account_id': linkedAccountId,
        'accent_color': accentColor,
      };

  factory DebtItem.fromMap(Map<String, Object?> map) => DebtItem(
        id: map['id'] as String,
        title: map['title'] as String? ?? 'Debt',
        totalAmount: (map['total_amount'] as num?)?.toInt() ?? 0,
        installmentAmount: (map['installment_amount'] as num?)?.toInt() ?? 0,
        paidInstallments: (map['paid_installments'] as num?)?.toInt() ?? 0,
        totalInstallments: (map['total_installments'] as num?)?.toInt() ?? 0,
        dueDate: DateTime.tryParse(map['due_date'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        frequency: map['frequency'] as String? ?? 'Monthly',
        linkedAccountId: map['linked_account_id'] as String?,
        accentColor: (map['accent_color'] as num?)?.toInt() ?? 0xFF2F74FF,
      );

  DebtItem copyWith({
    String? id,
    String? title,
    int? totalAmount,
    int? installmentAmount,
    int? paidInstallments,
    int? totalInstallments,
    DateTime? dueDate,
    String? frequency,
    String? linkedAccountId,
    int? accentColor,
    bool clearLinkedAccount = false,
  }) => DebtItem(
        id: id ?? this.id,
        title: title ?? this.title,
        totalAmount: totalAmount ?? this.totalAmount,
        installmentAmount: installmentAmount ?? this.installmentAmount,
        paidInstallments: paidInstallments ?? this.paidInstallments,
        totalInstallments: totalInstallments ?? this.totalInstallments,
        dueDate: dueDate ?? this.dueDate,
        frequency: frequency ?? this.frequency,
        linkedAccountId: clearLinkedAccount
            ? null
            : linkedAccountId ?? this.linkedAccountId,
        accentColor: accentColor ?? this.accentColor,
      );
}

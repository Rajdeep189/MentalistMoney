/// Installment frequency for a debt / EMI.
enum DebtFrequency { monthly, quarterly, yearly }

extension DebtFrequencyX on DebtFrequency {
  String get label => switch (this) {
        DebtFrequency.monthly => 'Monthly',
        DebtFrequency.quarterly => '3-Month',
        DebtFrequency.yearly => 'Yearly',
      };

  static DebtFrequency fromString(String raw) {
    for (final frequency in DebtFrequency.values) {
      if (frequency.name == raw) return frequency;
    }
    return DebtFrequency.monthly;
  }
}

/// A loan / EMI / recurring obligation tracked by the simulator.
class DebtItem {
  final int? id;
  final String title;
  final double totalAmount;
  final double installmentAmount;
  final int paidInstallments;
  final int totalInstallments;
  final DateTime dueDate;
  final DebtFrequency frequency;
  final int linkedAccountId;
  final int accentColor;

  const DebtItem({
    this.id,
    required this.title,
    required this.totalAmount,
    required this.installmentAmount,
    required this.paidInstallments,
    required this.totalInstallments,
    required this.dueDate,
    required this.frequency,
    required this.linkedAccountId,
    required this.accentColor,
  });

  /// 0.0 .. 1.0 repayment progress.
  double get progress {
    if (totalInstallments <= 0) return 0;
    return (paidInstallments / totalInstallments).clamp(0.0, 1.0);
  }

  double get remainingAmount => (totalInstallments - paidInstallments) * installmentAmount;

  bool get isSettled => paidInstallments >= totalInstallments;

  DebtItem copyWith({
    int? id,
    String? title,
    double? totalAmount,
    double? installmentAmount,
    int? paidInstallments,
    int? totalInstallments,
    DateTime? dueDate,
    DebtFrequency? frequency,
    int? linkedAccountId,
    int? accentColor,
  }) {
    return DebtItem(
      id: id ?? this.id,
      title: title ?? this.title,
      totalAmount: totalAmount ?? this.totalAmount,
      installmentAmount: installmentAmount ?? this.installmentAmount,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      dueDate: dueDate ?? this.dueDate,
      frequency: frequency ?? this.frequency,
      linkedAccountId: linkedAccountId ?? this.linkedAccountId,
      accentColor: accentColor ?? this.accentColor,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'total_amount': totalAmount,
      'installment_amount': installmentAmount,
      'paid_installments': paidInstallments,
      'total_installments': totalInstallments,
      'due_date': dueDate.millisecondsSinceEpoch,
      'frequency': frequency.name,
      'linked_account_id': linkedAccountId,
      'accent_color': accentColor,
    };
  }

  factory DebtItem.fromMap(Map<String, Object?> map) {
    return DebtItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      installmentAmount: (map['installment_amount'] as num).toDouble(),
      paidInstallments: map['paid_installments'] as int,
      totalInstallments: map['total_installments'] as int,
      dueDate: DateTime.fromMillisecondsSinceEpoch(map['due_date'] as int),
      frequency: DebtFrequencyX.fromString(map['frequency'] as String),
      linkedAccountId: map['linked_account_id'] as int,
      accentColor: map['accent_color'] as int,
    );
  }
}

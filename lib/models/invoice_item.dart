import 'dart:convert';

/// Invoice lifecycle status.
enum InvoiceStatus { pending, paid }

extension InvoiceStatusX on InvoiceStatus {
  String get label => switch (this) {
        InvoiceStatus.pending => 'Pending',
        InvoiceStatus.paid => 'Paid',
      };

  static InvoiceStatus fromString(String raw) {
    for (final status in InvoiceStatus.values) {
      if (status.name == raw) return status;
    }
    return InvoiceStatus.pending;
  }
}

/// One line on an invoice (description × quantity × unit price).
class InvoiceLineItem {
  final String description;
  final double quantity;
  final double unitPrice;

  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
  });

  double get amount => quantity * unitPrice;

  Map<String, Object?> toJson() {
    return {
      'description': description,
      'quantity': quantity,
      'unit_price': unitPrice,
    };
  }

  factory InvoiceLineItem.fromJson(Map<String, Object?> json) {
    return InvoiceLineItem(
      description: json['description'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unitPrice: (json['unit_price'] as num).toDouble(),
    );
  }
}

/// A bill / invoice the user has issued or received.
class InvoiceItem {
  final int? id;
  final String invoiceCode;
  final DateTime issuedDate;
  final DateTime dueDate;
  final String autoReminderNote;
  final String fromName;
  final String forName;
  final List<InvoiceLineItem> lineItems;
  final double taxPercent;
  final double totalAmount;
  final InvoiceStatus status;
  final int? linkedTransactionId;

  const InvoiceItem({
    this.id,
    required this.invoiceCode,
    required this.issuedDate,
    required this.dueDate,
    required this.autoReminderNote,
    required this.fromName,
    required this.forName,
    required this.lineItems,
    required this.taxPercent,
    required this.totalAmount,
    required this.status,
    this.linkedTransactionId,
  });

  double get subtotal => lineItems.fold(0.0, (sum, item) => sum + item.amount);

  double get taxAmount => subtotal * (taxPercent / 100.0);

  bool get isOverdue => status == InvoiceStatus.pending && dueDate.isBefore(DateTime.now());

  InvoiceItem copyWith({
    int? id,
    String? invoiceCode,
    DateTime? issuedDate,
    DateTime? dueDate,
    String? autoReminderNote,
    String? fromName,
    String? forName,
    List<InvoiceLineItem>? lineItems,
    double? taxPercent,
    double? totalAmount,
    InvoiceStatus? status,
    int? linkedTransactionId,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      issuedDate: issuedDate ?? this.issuedDate,
      dueDate: dueDate ?? this.dueDate,
      autoReminderNote: autoReminderNote ?? this.autoReminderNote,
      fromName: fromName ?? this.fromName,
      forName: forName ?? this.forName,
      lineItems: lineItems ?? this.lineItems,
      taxPercent: taxPercent ?? this.taxPercent,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'invoice_code': invoiceCode,
      'issued_date': issuedDate.millisecondsSinceEpoch,
      'due_date': dueDate.millisecondsSinceEpoch,
      'auto_reminder_note': autoReminderNote,
      'from_name': fromName,
      'for_name': forName,
      'line_items_json': jsonEncode(lineItems.map((e) => e.toJson()).toList()),
      'tax_percent': taxPercent,
      'total_amount': totalAmount,
      'status': status.name,
      'linked_transaction_id': linkedTransactionId,
    };
  }

  factory InvoiceItem.fromMap(Map<String, Object?> map) {
    final rawItems = jsonDecode((map['line_items_json'] as String?) ?? '[]') as List;
    final items = rawItems
        .map((e) => InvoiceLineItem.fromJson(Map<String, Object?>.from(e as Map)))
        .toList();
    return InvoiceItem(
      id: map['id'] as int?,
      invoiceCode: map['invoice_code'] as String,
      issuedDate: DateTime.fromMillisecondsSinceEpoch(map['issued_date'] as int),
      dueDate: DateTime.fromMillisecondsSinceEpoch(map['due_date'] as int),
      autoReminderNote: (map['auto_reminder_note'] as String?) ?? '',
      fromName: (map['from_name'] as String?) ?? '',
      forName: (map['for_name'] as String?) ?? '',
      lineItems: items,
      taxPercent: (map['tax_percent'] as num).toDouble(),
      totalAmount: (map['total_amount'] as num).toDouble(),
      status: InvoiceStatusX.fromString(map['status'] as String),
      linkedTransactionId: map['linked_transaction_id'] as int?,
    );
  }
}

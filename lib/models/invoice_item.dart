import 'dart:convert';

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.unitAmount,
  });

  final String description;
  final double quantity;
  /// Unit amount in integer minor currency units.
  final int unitAmount;
  int get totalAmount => (quantity * unitAmount).round();

  Map<String, Object?> toMap() => {
        'description': description,
        'quantity': quantity,
        'unit_amount': unitAmount,
      };

  factory InvoiceLineItem.fromMap(Map<String, Object?> map) => InvoiceLineItem(
        description: map['description'] as String? ?? '',
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        unitAmount: (map['unit_amount'] as num?)?.toInt() ?? 0,
      );
}

class InvoiceItem {
  const InvoiceItem({
    required this.id,
    required this.invoiceCode,
    required this.issuedDate,
    required this.dueDate,
    required this.fromName,
    required this.forName,
    required this.lineItems,
    required this.taxPercent,
    required this.totalAmount,
    required this.status,
    this.autoReminderNote = '',
    this.linkedTransactionId,
  });

  final String id;
  final String invoiceCode;
  final DateTime issuedDate;
  final DateTime dueDate;
  final String autoReminderNote;
  final String fromName;
  final String forName;
  final List<InvoiceLineItem> lineItems;
  final double taxPercent;
  /// Total in integer minor currency units.
  final int totalAmount;
  final String status;
  final String? linkedTransactionId;

  String get lineItemsJson => jsonEncode(lineItems.map((item) => item.toMap()).toList());

  Map<String, Object?> toMap() => {
        'id': id,
        'invoice_code': invoiceCode,
        'issued_date': issuedDate.toIso8601String(),
        'due_date': dueDate.toIso8601String(),
        'auto_reminder_note': autoReminderNote,
        'from_name': fromName,
        'for_name': forName,
        'line_items_json': lineItemsJson,
        'tax_percent': taxPercent,
        'total_amount': totalAmount,
        'status': status,
        'linked_transaction_id': linkedTransactionId,
      };

  factory InvoiceItem.fromMap(Map<String, Object?> map) {
    final rawItems = map['line_items_json'] as String? ?? '[]';
    var parsedItems = const <InvoiceLineItem>[];
    try {
      final decoded = jsonDecode(rawItems);
      parsedItems = decoded is List
          ? decoded
              .whereType<Map>()
              .map((item) => InvoiceLineItem.fromMap(
                    Map<String, Object?>.from(item),
                  ))
              .toList(growable: false)
          : const [];
    } on FormatException {
      parsedItems = const [];
    }
    return InvoiceItem(
      id: map['id'] as String,
      invoiceCode: map['invoice_code'] as String? ?? '',
      issuedDate: DateTime.tryParse(map['issued_date'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      dueDate: DateTime.tryParse(map['due_date'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      autoReminderNote: map['auto_reminder_note'] as String? ?? '',
      fromName: map['from_name'] as String? ?? '',
      forName: map['for_name'] as String? ?? '',
      lineItems: parsedItems,
      taxPercent: (map['tax_percent'] as num?)?.toDouble() ?? 0,
      totalAmount: (map['total_amount'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'Pending',
      linkedTransactionId: map['linked_transaction_id'] as String?,
    );
  }

  InvoiceItem copyWith({
    String? id,
    String? invoiceCode,
    DateTime? issuedDate,
    DateTime? dueDate,
    String? autoReminderNote,
    String? fromName,
    String? forName,
    List<InvoiceLineItem>? lineItems,
    double? taxPercent,
    int? totalAmount,
    String? status,
    String? linkedTransactionId,
    bool clearLinkedTransaction = false,
  }) => InvoiceItem(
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
        linkedTransactionId: clearLinkedTransaction
            ? null
            : linkedTransactionId ?? this.linkedTransactionId,
      );
}

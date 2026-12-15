import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../core/services/notification_service.dart';
import '../models/invoice_item.dart';
import 'transactions_provider.dart';

class InvoicesNotifier extends StateNotifier<List<InvoiceItem>> {
  InvoicesNotifier(this._ref) : super([]) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    state = await DbHelper.instance.getInvoices();
  }

  Future<InvoiceItem> add(InvoiceItem invoice) async {
    final id = await DbHelper.instance.insertInvoice(invoice);
    final created = invoice.copyWith(id: id);
    state = [created, ...state];
    await NotificationService.instance.scheduleInvoiceReminder(created);
    return created;
  }

  Future<void> update(InvoiceItem invoice) async {
    await DbHelper.instance.updateInvoice(invoice);
    state = [
      for (final item in state) item.id == invoice.id ? invoice : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteInvoice(id);
    state = state.where((item) => item.id != id).toList();
    await NotificationService.instance.cancelInvoiceReminder(id);
  }

  /// Marks an invoice paid: records a debit transaction against the
  /// primary account and cancels its reminder.
  Future<void> markPaid(int id, int accountId) async {
    final invoice = state.firstWhere((i) => i.id == id);
    final transaction = await _ref.read(transactionsProvider.notifier).record(
          accountId: accountId,
          title: 'Invoice ${invoice.invoiceCode}',
          subtitle: invoice.forName.isNotEmpty ? 'For ${invoice.forName}' : 'Invoice payment',
          category: 'Bills & Utilities',
          amount: invoice.totalAmount,
          isCredit: false,
          paymentMethod: 'Bank Transfer',
        );
    await update(
      invoice.copyWith(status: InvoiceStatus.paid, linkedTransactionId: transaction.id),
    );
    await NotificationService.instance.cancelInvoiceReminder(id);
  }
}

final invoicesProvider =
    StateNotifierProvider<InvoicesNotifier, List<InvoiceItem>>(
  (ref) => InvoicesNotifier(ref),
);

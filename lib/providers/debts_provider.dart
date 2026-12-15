import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/debt_item.dart';
import 'transactions_provider.dart';

class DebtsNotifier extends StateNotifier<List<DebtItem>> {
  DebtsNotifier(this._ref) : super([]) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    state = await DbHelper.instance.getDebts();
  }

  Future<DebtItem> add(DebtItem debt) async {
    final id = await DbHelper.instance.insertDebt(debt);
    final created = debt.copyWith(id: id);
    state = [...state, created];
    return created;
  }

  Future<void> update(DebtItem debt) async {
    await DbHelper.instance.updateDebt(debt);
    state = [
      for (final item in state) item.id == debt.id ? debt : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteDebt(id);
    state = state.where((item) => item.id != id).toList();
  }

  /// Pays one installment: records a debit transaction and advances the
  /// paid-installment counter (rolling the due date forward).
  Future<void> payInstallment(int id) async {
    final debt = state.firstWhere((d) => d.id == id);
    if (debt.isSettled) return;

    await _ref.read(transactionsProvider.notifier).record(
          accountId: debt.linkedAccountId,
          title: debt.title,
          subtitle: 'Installment ${debt.paidInstallments + 1} of ${debt.totalInstallments}',
          category: 'Transfer',
          amount: debt.installmentAmount,
          isCredit: false,
          paymentMethod: 'Bank Transfer',
        );

    final nextDue = switch (debt.frequency) {
      DebtFrequency.monthly => DateTime(debt.dueDate.year, debt.dueDate.month + 1, debt.dueDate.day),
      DebtFrequency.quarterly => DateTime(debt.dueDate.year, debt.dueDate.month + 3, debt.dueDate.day),
      DebtFrequency.yearly => DateTime(debt.dueDate.year + 1, debt.dueDate.month, debt.dueDate.day),
    };

    await update(
      debt.copyWith(
        paidInstallments: debt.paidInstallments + 1,
        dueDate: nextDue,
      ),
    );
  }
}

final debtsProvider =
    StateNotifierProvider<DebtsNotifier, List<DebtItem>>(
  (ref) => DebtsNotifier(ref),
);

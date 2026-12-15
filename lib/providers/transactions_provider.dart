import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../core/utils/id_generator.dart';
import '../models/bank_transaction.dart';
import 'accounts_provider.dart';

class TransactionsNotifier extends StateNotifier<List<BankTransaction>> {
  TransactionsNotifier(this._ref) : super([]) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    state = await DbHelper.instance.getTransactions(limit: 1000);
  }

  /// Records a transaction and applies its balance effect to the account.
  /// Returns the persisted transaction (with id + UTR).
  Future<BankTransaction> record({
    required int accountId,
    int? cardId,
    required String title,
    required String subtitle,
    required String category,
    required double amount,
    required bool isCredit,
    required String paymentMethod,
    String note = '',
    String status = 'Success',
  }) async {
    final transaction = BankTransaction(
      utrId: IdGenerator.utrId(),
      accountId: accountId,
      cardId: cardId,
      title: title,
      subtitle: subtitle,
      category: category,
      amount: amount,
      isCredit: isCredit,
      timestamp: DateTime.now(),
      paymentMethod: paymentMethod,
      status: status,
      note: note,
    );
    final id = await DbHelper.instance.insertTransaction(transaction);
    final created = transaction.copyWith(id: id);
    state = [created, ...state];

    await DbHelper.instance.updateAccountBalance(
      accountId,
      isCredit ? amount : -amount,
    );
    await _ref.read(accountsProvider.notifier).refresh();
    return created;
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteTransaction(id);
    state = state.where((item) => item.id != id).toList();
  }

  /// Moves money between two of the user's own accounts in one operation:
  /// a debit on [fromAccountId] and a credit on [toAccountId].
  Future<void> transferBetweenAccounts({
    required int fromAccountId,
    required int toAccountId,
    required double amount,
    String note = '',
  }) async {
    await record(
      accountId: fromAccountId,
      title: 'Own transfer',
      subtitle: 'To account #$toAccountId',
      category: 'Transfer',
      amount: amount,
      isCredit: false,
      paymentMethod: 'Internal',
      note: note,
    );
    await record(
      accountId: toAccountId,
      title: 'Own transfer',
      subtitle: 'From account #$fromAccountId',
      category: 'Transfer',
      amount: amount,
      isCredit: true,
      paymentMethod: 'Internal',
      note: note,
    );
  }

  Future<void> clearAll() async {
    for (final item in state) {
      await DbHelper.instance.deleteTransaction(item.id!);
    }
    state = [];
  }
}

final transactionsProvider =
    StateNotifierProvider<TransactionsNotifier, List<BankTransaction>>(
  (ref) => TransactionsNotifier(ref),
);

/// One transaction looked up by its database id.
final transactionByIdProvider =
    Provider.family<BankTransaction?, int>((ref, id) {
  for (final transaction in ref.watch(transactionsProvider)) {
    if (transaction.id == id) return transaction;
  }
  return null;
});

/// Total debits recorded against a card during the current calendar month.
final monthlyCardUsageProvider = Provider.family<double, int>((ref, cardId) {
  final now = DateTime.now();
  final monthStart = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
  double total = 0;
  for (final transaction in ref.watch(transactionsProvider)) {
    if (transaction.cardId == cardId &&
        !transaction.isCredit &&
        transaction.timestamp.millisecondsSinceEpoch >= monthStart) {
      total += transaction.amount;
    }
  }
  return total;
});

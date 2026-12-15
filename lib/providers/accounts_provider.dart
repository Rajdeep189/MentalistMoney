import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/bank_account.dart';

class AccountsNotifier extends StateNotifier<List<BankAccount>> {
  AccountsNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getAccounts();
  }

  Future<BankAccount> add(BankAccount account) async {
    final id = await DbHelper.instance.insertAccount(account);
    final created = account.copyWith(id: id);
    state = [...state, created];
    return created;
  }

  Future<void> update(BankAccount account) async {
    await DbHelper.instance.updateAccount(account);
    state = [
      for (final item in state) item.id == account.id ? account : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteAccount(id);
    state = state.where((item) => item.id != id).toList();
  }

  Future<void> adjustBalance(int id, double delta) async {
    await DbHelper.instance.updateAccountBalance(id, delta);
    await refresh();
  }

  Future<void> setPrimary(int id) async {
    await DbHelper.instance.setPrimaryAccount(id);
    state = [
      for (final item in state) item.copyWith(isPrimary: item.id == id),
    ];
  }
}

final accountsProvider =
    StateNotifierProvider<AccountsNotifier, List<BankAccount>>(
  (ref) => AccountsNotifier(),
);

/// Sum of every account balance.
final totalBalanceProvider = Provider<double>(
  (ref) => ref.watch(accountsProvider).fold(0.0, (sum, a) => sum + a.balance),
);

/// The primary account, falling back to the first one.
final primaryAccountProvider = Provider<BankAccount?>((ref) {
  final accounts = ref.watch(accountsProvider);
  for (final account in accounts) {
    if (account.isPrimary) return account;
  }
  return accounts.isEmpty ? null : accounts.first;
});

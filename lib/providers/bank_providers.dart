import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/db_helper.dart';
import '../models/bank_account.dart';
import '../models/bank_transaction.dart';
import '../models/virtual_card.dart';
import '../models/savings_box.dart';
import '../models/debt_item.dart';
import '../models/invoice_item.dart';
import '../models/deposit_plan.dart';
import '../models/beneficiary.dart';
import '../core/utils/id_generator.dart';

final bankDatabaseProvider = Provider<DbHelper>((ref) {
  final db = DbHelper();
  ref.onDispose(() { db.close(); });
  return db;
});

/// Reloads from SQLite after each successful write, never maintaining a second
/// independent source of truth. Other tables are available through DbHelper.
final bankAccountsProvider = StateNotifierProvider<BankAccountsController, AsyncValue<List<BankAccount>>>((ref) => BankAccountsController(ref.watch(bankDatabaseProvider)));
class BankAccountsController extends StateNotifier<AsyncValue<List<BankAccount>>> {
  BankAccountsController(this.db) : super(const AsyncValue.loading()) { reload(); }
  final DbHelper db;
  Future<void> reload() async {
    state = await AsyncValue.guard(() async => (await db.all('accounts')).map(BankAccount.fromMap).toList());
  }
  Future<void> save(BankAccount account) async {
    final rows = await db.update('accounts', account.id, account.toMap());
    if (rows == 0) await db.insert('accounts', account.toMap());
    await reload();
  }
  Future<void> remove(String id) async { await db.delete('accounts', id); await reload(); }
}

final bankTransactionsProvider = StateNotifierProvider<BankTransactionsController, AsyncValue<List<BankTransaction>>>((ref) => BankTransactionsController(ref.watch(bankDatabaseProvider)));
class BankTransactionsController extends StateNotifier<AsyncValue<List<BankTransaction>>> {
  BankTransactionsController(this.db) : super(const AsyncValue.loading()) { reload(); }
  final DbHelper db;
  Future<void> reload() async {
    state = await AsyncValue.guard(() async {
      final rows = await (await db.database).query('transactions', orderBy: 'created_at DESC, rowid DESC');
      return rows.map(BankTransaction.fromMap).toList();
    });
  }
}

/// Updates balances and ledger entries in a single SQLite transaction.
Future<void> changeBalance(WidgetRef ref, BankAccount account, int amount, String mode, {String? description}) async {
  final db = await ref.read(bankDatabaseProvider).database;
  await db.transaction((txn) async {
    final rows = await txn.query('accounts', where: 'id = ?', whereArgs: [account.id]);
    if (rows.isEmpty) throw StateError('Account no longer exists');
    final current = rows.single['balance_minor'] as int;
    final target = mode == 'set' ? amount : mode == 'add' ? current + amount : current - amount;
    if (target < 0) throw StateError('Insufficient demo balance');
    final delta = target - current;
    if (delta == 0) return;
    await txn.update('accounts', {'balance_minor': target, 'balance': target}, where: 'id = ?', whereArgs: [account.id]);
    await txn.insert('transactions', BankTransaction(id: IdGenerator.create(), accountId: account.id, description: description ?? 'Balance adjustment', amountMinor: delta.abs(), type: delta > 0 ? 'credit' : 'debit', createdAt: DateTime.now().toIso8601String()).toMap());
  });
  await ref.read(bankAccountsProvider.notifier).reload();
  await ref.read(bankTransactionsProvider.notifier).reload();
}

final savingsBoxesProvider = StateNotifierProvider<DbListController<SavingsBox>, AsyncValue<List<SavingsBox>>>((ref) => DbListController(ref.watch(bankDatabaseProvider), 'savings_boxes', SavingsBox.fromMap));
final debtsProvider = StateNotifierProvider<DbListController<DebtItem>, AsyncValue<List<DebtItem>>>((ref) => DbListController(ref.watch(bankDatabaseProvider), 'debts', DebtItem.fromMap));
final invoicesProvider = StateNotifierProvider<DbListController<InvoiceItem>, AsyncValue<List<InvoiceItem>>>((ref) => DbListController(ref.watch(bankDatabaseProvider), 'invoices', InvoiceItem.fromMap));
final depositsProvider = StateNotifierProvider<DbListController<DepositPlan>, AsyncValue<List<DepositPlan>>>((ref) => DbListController(ref.watch(bankDatabaseProvider), 'deposits', DepositPlan.fromMap));
final beneficiariesProvider = StateNotifierProvider<DbListController<Beneficiary>, AsyncValue<List<Beneficiary>>>((ref) => DbListController(ref.watch(bankDatabaseProvider), 'beneficiaries', Beneficiary.fromMap));

final virtualCardsProvider = StateNotifierProvider<VirtualCardsController, AsyncValue<List<VirtualCard>>>((ref) => VirtualCardsController(ref.watch(bankDatabaseProvider)));
class VirtualCardsController extends StateNotifier<AsyncValue<List<VirtualCard>>> {
  VirtualCardsController(this.db) : super(const AsyncValue.loading()) { reload(); }
  final DbHelper db;
  Future<void> reload() async {
    state = await AsyncValue.guard(() async => (await db.all('cards')).map(VirtualCard.fromMap).toList());
  }
  Future<void> save(VirtualCard card) async {
    final changed = await db.update('cards', card.id, card.toMap());
    if (changed == 0) await db.insert('cards', card.toMap());
    await reload();
  }
  Future<void> remove(String id) async { await db.delete('cards', id); await reload(); }
}

/// Reusable handwritten StateNotifier for small SQLite-backed collections.
/// Each save is committed before the state is refreshed from the database.
class DbListController<T> extends StateNotifier<AsyncValue<List<T>>> {
  DbListController(this.db, this.table, this.decode)
      : super(const AsyncValue.loading()) {
    reload();
  }

  final DbHelper db;
  final String table;
  final T Function(Map<String, Object?>) decode;

  Future<void> reload() async {
    state = await AsyncValue.guard(() async {
      final rows = await db.all(table);
      return rows.map(decode).toList(growable: false);
    });
  }

  Future<void> save(Object model) async {
    await db.upsert(table, _modelMap(model));
    await reload();
  }

  Future<void> remove(String id) async {
    await db.delete(table, id);
    await reload();
  }

  Map<String, Object?> _modelMap(Object value) {
    if (value is Map<String, Object?>) return value;
    final dynamic model = value;
    final Object? result = model.toMap();
    if (result is Map<String, Object?>) return result;
    if (result is Map) return Map<String, Object?>.from(result);
    throw ArgumentError.value(value, 'value', 'Model must implement toMap()');
  }
}

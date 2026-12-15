import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/db_helper.dart';
import '../models/bank_account.dart';
import '../models/bank_transaction.dart';
import '../models/virtual_card.dart';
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
    await txn.update('accounts', {'balance_minor': target}, where: 'id = ?', whereArgs: [account.id]);
    await txn.insert('transactions', BankTransaction(id: IdGenerator.create(), accountId: account.id, description: description ?? 'Balance adjustment', amountMinor: delta.abs(), type: delta > 0 ? 'credit' : 'debit', createdAt: DateTime.now().toIso8601String()).toMap());
  });
  await ref.read(bankAccountsProvider.notifier).reload();
  await ref.read(bankTransactionsProvider.notifier).reload();
}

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

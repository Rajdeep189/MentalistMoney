import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Independent simulator database. Monetary amounts are integer minor units.
/// Callers must await writes; SQLite commits each operation before it returns.
class DbHelper {
  DbHelper({DatabaseFactory? factory, String? databasePath})
      : _factory = factory ?? databaseFactory, _path = databasePath;
  final DatabaseFactory _factory;
  final String? _path;
  Future<Database>? _opening;
  static const tables = {'accounts', 'transactions', 'cards', 'beneficiaries', 'deposits', 'loans'};

  Future<Database> get database => _opening ??= _open();
  Future<Database> _open() async {
    final path = _path ?? p.join(await _factory.getDatabasesPath(), 'aura_simulator.db');
    try {
      return await _factory.openDatabase(path, options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute("ALTER TABLE accounts ADD COLUMN type TEXT NOT NULL DEFAULT 'Savings'");
            await db.execute("ALTER TABLE accounts ADD COLUMN ifsc TEXT NOT NULL DEFAULT ''");
          }
        },
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute("CREATE TABLE accounts (id TEXT PRIMARY KEY, name TEXT NOT NULL, account_number TEXT NOT NULL, currency TEXT NOT NULL, balance_minor INTEGER NOT NULL, type TEXT NOT NULL DEFAULT 'Savings', ifsc TEXT NOT NULL DEFAULT '')");
          await db.execute('CREATE TABLE transactions (id TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, description TEXT NOT NULL, amount_minor INTEGER NOT NULL, type TEXT NOT NULL, created_at TEXT NOT NULL)');
          await db.execute('CREATE TABLE cards (id TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, label TEXT NOT NULL, last_four TEXT NOT NULL, status TEXT NOT NULL)');
          await db.execute('CREATE TABLE beneficiaries (id TEXT PRIMARY KEY, name TEXT NOT NULL, account_number TEXT NOT NULL, bank_name TEXT NOT NULL, routing_code TEXT NOT NULL)');
          await db.execute('CREATE TABLE deposits (id TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, type TEXT NOT NULL CHECK (type IN (\'FD\', \'RD\')), principal_minor INTEGER NOT NULL, interest_rate REAL NOT NULL, maturity_date TEXT NOT NULL)');
          await db.execute('CREATE TABLE loans (id TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, name TEXT NOT NULL, principal_minor INTEGER NOT NULL, outstanding_minor INTEGER NOT NULL, interest_rate REAL NOT NULL)');
        },
      ));
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }
  void _validate(String table) { if (!tables.contains(table)) throw ArgumentError.value(table, 'table', 'Unknown table'); }
  Future<List<Map<String, Object?>>> all(String table) async { _validate(table); return (await database).query(table); }
  Future<int> insert(String table, Map<String, Object?> values) async { _validate(table); return (await database).insert(table, values); }
  Future<int> update(String table, String id, Map<String, Object?> values) async { _validate(table); return (await database).update(table, values, where: 'id = ?', whereArgs: [id]); }
  Future<int> delete(String table, String id) async { _validate(table); return (await database).delete(table, where: 'id = ?', whereArgs: [id]); }
  Future<void> close() async { final db = await database; await db.close(); _opening = null; }
}

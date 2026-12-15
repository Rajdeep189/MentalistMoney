import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// On-device SQLite source of truth for the offline banking simulator.
/// Money values are integer minor units (paise, cents, etc.).
class DbHelper {
  DbHelper({DatabaseFactory? factory, String? databasePath})
      : _factory = factory ?? databaseFactory,
        _path = databasePath;

  final DatabaseFactory _factory;
  final String? _path;
  Future<Database>? _opening;

  static const tables = <String>{
    'accounts',
    'savings_boxes',
    'transactions',
    'cards',
    'debts',
    'invoices',
    'deposits',
    'beneficiaries',
    'loans',
  };

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = _path ?? p.join(await _factory.getDatabasesPath(), 'aura_simulator.db');
    try {
      return await _factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 4,
          onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) => _createSchema(db),
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion < 2) {
              await _addColumn(db, 'accounts', "type TEXT NOT NULL DEFAULT 'Savings'");
              await _addColumn(db, 'accounts', "ifsc TEXT NOT NULL DEFAULT ''");
            }
            if (oldVersion < 3) {
              await _upgradeCardsV3(db);
            }
            if (oldVersion < 4) {
              await _upgradeSchemaV4(db);
            }
          },
        ),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        account_number TEXT NOT NULL DEFAULT '',
        currency TEXT NOT NULL DEFAULT 'INR',
        balance_minor INTEGER NOT NULL DEFAULT 0,
        balance INTEGER NOT NULL DEFAULT 0,
        type TEXT NOT NULL DEFAULT 'Savings',
        ifsc TEXT NOT NULL DEFAULT '',
        tag_color INTEGER NOT NULL DEFAULT 4281300223,
        is_primary INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        utr_id TEXT NOT NULL DEFAULT '',
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
        card_id TEXT REFERENCES cards(id) ON DELETE SET NULL,
        description TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL DEFAULT '',
        subtitle TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Other',
        amount_minor INTEGER NOT NULL DEFAULT 0,
        amount INTEGER NOT NULL DEFAULT 0,
        is_credit INTEGER NOT NULL DEFAULT 0,
        type TEXT NOT NULL DEFAULT 'debit',
        created_at TEXT NOT NULL DEFAULT '',
        timestamp TEXT NOT NULL DEFAULT '',
        payment_method TEXT NOT NULL DEFAULT 'Demo',
        status TEXT NOT NULL DEFAULT 'Completed',
        note TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE cards (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
        linked_account_id TEXT NOT NULL DEFAULT '',
        label TEXT NOT NULL DEFAULT 'Virtual card',
        last_four TEXT NOT NULL DEFAULT '0000',
        status TEXT NOT NULL DEFAULT 'active',
        card_number TEXT NOT NULL DEFAULT '',
        holder_name TEXT NOT NULL DEFAULT 'CARDHOLDER',
        cardholder_name TEXT NOT NULL DEFAULT 'CARDHOLDER',
        expiry TEXT NOT NULL DEFAULT '01/30',
        expiry_month INTEGER NOT NULL DEFAULT 1,
        expiry_year INTEGER NOT NULL DEFAULT 2030,
        cvv TEXT NOT NULL DEFAULT '000',
        network TEXT NOT NULL DEFAULT 'Visa',
        card_type TEXT NOT NULL DEFAULT 'Debit',
        finish TEXT NOT NULL DEFAULT 'Metallic Obsidian',
        style_preset TEXT NOT NULL DEFAULT 'Metallic Obsidian',
        frozen INTEGER NOT NULL DEFAULT 0,
        is_frozen INTEGER NOT NULL DEFAULT 0,
        online_limit_minor INTEGER NOT NULL DEFAULT 5000000,
        monthly_limit INTEGER NOT NULL DEFAULT 5000000,
        tap_limit_minor INTEGER NOT NULL DEFAULT 1000000,
        wifi_limit INTEGER NOT NULL DEFAULT 1000000,
        atm_limit_minor INTEGER NOT NULL DEFAULT 2000000,
        atm_limit INTEGER NOT NULL DEFAULT 2000000,
        international_enabled INTEGER NOT NULL DEFAULT 0,
        credit_limit_minor INTEGER NOT NULL DEFAULT 0,
        overall_limit INTEGER NOT NULL DEFAULT 0,
        used_balance_minor INTEGER NOT NULL DEFAULT 0,
        balance_or_used INTEGER NOT NULL DEFAULT 0,
        pin TEXT NOT NULL DEFAULT '1234'
      )
    ''');
    await db.execute('''
      CREATE TABLE savings_boxes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        target_amount INTEGER NOT NULL DEFAULT 0,
        saved_amount INTEGER NOT NULL DEFAULT 0,
        icon_code TEXT NOT NULL DEFAULT 'savings',
        tag_color INTEGER NOT NULL DEFAULT 4281300223,
        linked_account_id TEXT REFERENCES accounts(id) ON DELETE SET NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        total_amount INTEGER NOT NULL DEFAULT 0,
        installment_amount INTEGER NOT NULL DEFAULT 0,
        paid_installments INTEGER NOT NULL DEFAULT 0,
        total_installments INTEGER NOT NULL DEFAULT 0,
        due_date TEXT NOT NULL,
        frequency TEXT NOT NULL DEFAULT 'Monthly',
        linked_account_id TEXT REFERENCES accounts(id) ON DELETE SET NULL,
        accent_color INTEGER NOT NULL DEFAULT 4281300223
      )
    ''');
    await db.execute('''
      CREATE TABLE invoices (
        id TEXT PRIMARY KEY,
        invoice_code TEXT NOT NULL,
        issued_date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        auto_reminder_note TEXT NOT NULL DEFAULT '',
        from_name TEXT NOT NULL DEFAULT '',
        for_name TEXT NOT NULL DEFAULT '',
        line_items_json TEXT NOT NULL DEFAULT '[]',
        tax_percent REAL NOT NULL DEFAULT 0,
        total_amount INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'Pending',
        linked_transaction_id TEXT REFERENCES transactions(id) ON DELETE SET NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE beneficiaries (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        account_number TEXT NOT NULL DEFAULT '',
        bank_name TEXT NOT NULL DEFAULT '',
        routing_code TEXT NOT NULL DEFAULT '',
        upi_id TEXT NOT NULL DEFAULT '',
        ifsc TEXT NOT NULL DEFAULT '',
        avatar_color INTEGER NOT NULL DEFAULT 4281300223
      )
    ''');
    await db.execute('''
      CREATE TABLE deposits (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
        type TEXT NOT NULL CHECK (type IN ('FD', 'RD')),
        principal_minor INTEGER NOT NULL DEFAULT 0,
        principal INTEGER NOT NULL DEFAULT 0,
        interest_rate REAL NOT NULL DEFAULT 0,
        rate REAL NOT NULL DEFAULT 0,
        maturity_date TEXT NOT NULL DEFAULT '',
        tenure_months INTEGER NOT NULL DEFAULT 0,
        start_date TEXT NOT NULL DEFAULT '',
        installments_paid INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE loans (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        principal_minor INTEGER NOT NULL,
        outstanding_minor INTEGER NOT NULL,
        interest_rate REAL NOT NULL
      )
    ''');
  }

  Future<void> _upgradeCardsV3(DatabaseExecutor db) async {
    final additions = <String>[
      "card_number TEXT NOT NULL DEFAULT ''",
      "cardholder_name TEXT NOT NULL DEFAULT 'CARDHOLDER'",
      'expiry_month INTEGER NOT NULL DEFAULT 1',
      'expiry_year INTEGER NOT NULL DEFAULT 2030',
      "cvv TEXT NOT NULL DEFAULT '000'",
      "network TEXT NOT NULL DEFAULT 'Visa'",
      "card_type TEXT NOT NULL DEFAULT 'Debit'",
      "finish TEXT NOT NULL DEFAULT 'Metallic Obsidian'",
      'frozen INTEGER NOT NULL DEFAULT 0',
      'online_limit_minor INTEGER NOT NULL DEFAULT 5000000',
      'tap_limit_minor INTEGER NOT NULL DEFAULT 1000000',
      'atm_limit_minor INTEGER NOT NULL DEFAULT 2000000',
      'international_enabled INTEGER NOT NULL DEFAULT 0',
      'credit_limit_minor INTEGER NOT NULL DEFAULT 0',
      'used_balance_minor INTEGER NOT NULL DEFAULT 0',
      "pin TEXT NOT NULL DEFAULT '1234'",
    ];
    for (final definition in additions) {
      await _addColumn(db, 'cards', definition);
    }
    await db.execute("UPDATE cards SET card_number = '453200000000' || last_four WHERE card_number = ''");
  }

  Future<void> _upgradeSchemaV4(DatabaseExecutor db) async {
    final additions = <String, List<String>>{
      'accounts': [
        'balance INTEGER NOT NULL DEFAULT 0',
        'tag_color INTEGER NOT NULL DEFAULT 4281300223',
        'is_primary INTEGER NOT NULL DEFAULT 0',
      ],
      'transactions': [
        "utr_id TEXT NOT NULL DEFAULT ''",
        'card_id TEXT',
        "title TEXT NOT NULL DEFAULT ''",
        "subtitle TEXT NOT NULL DEFAULT ''",
        "category TEXT NOT NULL DEFAULT 'Other'",
        'amount INTEGER NOT NULL DEFAULT 0',
        'is_credit INTEGER NOT NULL DEFAULT 0',
        "timestamp TEXT NOT NULL DEFAULT ''",
        "payment_method TEXT NOT NULL DEFAULT 'Demo'",
        "status TEXT NOT NULL DEFAULT 'Completed'",
        "note TEXT NOT NULL DEFAULT ''",
      ],
      'cards': [
        "linked_account_id TEXT NOT NULL DEFAULT ''",
        "holder_name TEXT NOT NULL DEFAULT 'CARDHOLDER'",
        "expiry TEXT NOT NULL DEFAULT '01/30'",
        "style_preset TEXT NOT NULL DEFAULT 'Metallic Obsidian'",
        'is_frozen INTEGER NOT NULL DEFAULT 0',
        'monthly_limit INTEGER NOT NULL DEFAULT 5000000',
        'wifi_limit INTEGER NOT NULL DEFAULT 1000000',
        'atm_limit INTEGER NOT NULL DEFAULT 2000000',
        'overall_limit INTEGER NOT NULL DEFAULT 0',
        'balance_or_used INTEGER NOT NULL DEFAULT 0',
      ],
      'beneficiaries': [
        "upi_id TEXT NOT NULL DEFAULT ''",
        "ifsc TEXT NOT NULL DEFAULT ''",
        'avatar_color INTEGER NOT NULL DEFAULT 4281300223',
      ],
      'deposits': [
        'principal INTEGER NOT NULL DEFAULT 0',
        'rate REAL NOT NULL DEFAULT 0',
        'tenure_months INTEGER NOT NULL DEFAULT 0',
        "start_date TEXT NOT NULL DEFAULT ''",
        'installments_paid INTEGER NOT NULL DEFAULT 0',
      ],
    };
    for (final entry in additions.entries) {
      for (final definition in entry.value) {
        await _addColumn(db, entry.key, definition);
      }
    }

    // Mirror old persisted fields into the new descriptive schema.
    await db.execute('UPDATE accounts SET balance = balance_minor');
    await db.execute("UPDATE transactions SET title = description, amount = amount_minor, timestamp = created_at, is_credit = CASE WHEN type = 'credit' THEN 1 ELSE 0 END");
    await db.execute("UPDATE cards SET linked_account_id = account_id, holder_name = cardholder_name, expiry = printf('%02d/%02d', expiry_month, expiry_year % 100), style_preset = finish, is_frozen = frozen, monthly_limit = online_limit_minor, wifi_limit = tap_limit_minor, atm_limit = atm_limit_minor, overall_limit = credit_limit_minor, balance_or_used = used_balance_minor");
    await db.execute('UPDATE deposits SET principal = principal_minor, rate = interest_rate');

    await db.execute('''CREATE TABLE IF NOT EXISTS savings_boxes (
      id TEXT PRIMARY KEY, name TEXT NOT NULL, target_amount INTEGER NOT NULL DEFAULT 0,
      saved_amount INTEGER NOT NULL DEFAULT 0, icon_code TEXT NOT NULL DEFAULT 'savings',
      tag_color INTEGER NOT NULL DEFAULT 4281300223,
      linked_account_id TEXT REFERENCES accounts(id) ON DELETE SET NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS debts (
      id TEXT PRIMARY KEY, title TEXT NOT NULL, total_amount INTEGER NOT NULL DEFAULT 0,
      installment_amount INTEGER NOT NULL DEFAULT 0, paid_installments INTEGER NOT NULL DEFAULT 0,
      total_installments INTEGER NOT NULL DEFAULT 0, due_date TEXT NOT NULL,
      frequency TEXT NOT NULL DEFAULT 'Monthly',
      linked_account_id TEXT REFERENCES accounts(id) ON DELETE SET NULL,
      accent_color INTEGER NOT NULL DEFAULT 4281300223)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS invoices (
      id TEXT PRIMARY KEY, invoice_code TEXT NOT NULL, issued_date TEXT NOT NULL,
      due_date TEXT NOT NULL, auto_reminder_note TEXT NOT NULL DEFAULT '',
      from_name TEXT NOT NULL DEFAULT '', for_name TEXT NOT NULL DEFAULT '',
      line_items_json TEXT NOT NULL DEFAULT '[]', tax_percent REAL NOT NULL DEFAULT 0,
      total_amount INTEGER NOT NULL DEFAULT 0, status TEXT NOT NULL DEFAULT 'Pending',
      linked_transaction_id TEXT REFERENCES transactions(id) ON DELETE SET NULL)''');
  }

  Future<void> _addColumn(DatabaseExecutor db, String table, String definition) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $definition');
    } on DatabaseException catch (error) {
      // An intermediate development build might already have the column.
      if (!error.toString().toLowerCase().contains('duplicate column')) rethrow;
    }
  }

  void _validate(String table) {
    if (!tables.contains(table)) {
      throw ArgumentError.value(table, 'table', 'Unknown table');
    }
  }

  Future<List<Map<String, Object?>>> all(String table) async {
    _validate(table);
    return (await database).query(table);
  }

  Future<Map<String, Object?>?> byId(String table, String id) async {
    _validate(table);
    final rows = await (await database).query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : rows.single;
  }

  Future<int> insert(String table, Map<String, Object?> values) async {
    _validate(table);
    return (await database).insert(table, values, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<int> update(String table, String id, Map<String, Object?> values) async {
    _validate(table);
    return (await database).update(table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> upsert(String table, Map<String, Object?> values) async {
    _validate(table);
    final id = values['id'];
    if (id == null) throw ArgumentError.value(values, 'values', 'An id is required');
    final db = await database;
    await db.transaction((txn) async {
      final changed = await txn.update(
        table,
        values,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (changed == 0) await txn.insert(table, values);
    });
  }

  Future<int> delete(String table, String id) async {
    _validate(table);
    return (await database).delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveAccount(Object account) async => upsert('accounts', _toMap(account));
  Future<void> saveSavingsBox(Object box) async => upsert('savings_boxes', _toMap(box));
  Future<void> saveCard(Object card) async => upsert('cards', _toMap(card));
  Future<void> saveTransaction(Object transaction) async => upsert('transactions', _toMap(transaction));
  Future<void> saveDebt(Object debt) async => upsert('debts', _toMap(debt));
  Future<void> saveInvoice(Object invoice) async => upsert('invoices', _toMap(invoice));
  Future<void> saveDeposit(Object deposit) async => upsert('deposits', _toMap(deposit));
  Future<void> saveBeneficiary(Object beneficiary) async => upsert('beneficiaries', _toMap(beneficiary));

  Map<String, Object?> _toMap(Object value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return Map<String, Object?>.from(value);
    // Models expose a handwritten SQLite mapper rather than generated code.
    final dynamic model = value;
    final Object? mapped = model.toMap();
    if (mapped is Map<String, Object?>) return mapped;
    if (mapped is Map) return Map<String, Object?>.from(mapped);
    throw ArgumentError.value(value, 'value', 'Expected a SQLite-mappable model');
  }

  Future<void> close() async {
    final opening = _opening;
    if (opening == null) return;
    final db = await opening;
    await db.close();
    _opening = null;
  }
}

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/bank_account.dart';
import '../../models/bank_transaction.dart';
import '../../models/beneficiary.dart';
import '../../models/debt_item.dart';
import '../../models/deposit_plan.dart';
import '../../models/invoice_item.dart';
import '../../models/savings_box.dart';
import '../../models/virtual_card.dart';

/// SQLite persistence for Vaulta.
///
/// 100% offline: a single `vaulta.db` file on the device. No cloud, no sync,
/// no external APIs. All mappers are hand-written (no code generation).
class DbHelper {
  static final DbHelper instance = DbHelper._();
  DbHelper._();

  static const String _dbName = 'vaulta.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = p.join(await getDatabasesPath(), _dbName);
    _database = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0,
        account_number TEXT NOT NULL,
        ifsc TEXT NOT NULL DEFAULT '',
        tag_color INTEGER NOT NULL,
        is_primary INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE savings_boxes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL DEFAULT 0,
        saved_amount REAL NOT NULL DEFAULT 0,
        icon_code INTEGER NOT NULL,
        tag_color INTEGER NOT NULL,
        linked_account_id INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        linked_account_id INTEGER NOT NULL,
        holder_name TEXT NOT NULL,
        card_number TEXT NOT NULL,
        expiry TEXT NOT NULL,
        cvv TEXT NOT NULL,
        network TEXT NOT NULL,
        card_type TEXT NOT NULL,
        balance_or_used REAL NOT NULL DEFAULT 0,
        monthly_limit REAL NOT NULL DEFAULT 0,
        overall_limit REAL NOT NULL DEFAULT 0,
        wifi_limit REAL NOT NULL DEFAULT 0,
        atm_limit REAL NOT NULL DEFAULT 0,
        pin TEXT NOT NULL DEFAULT '',
        is_frozen INTEGER NOT NULL DEFAULT 0,
        style_preset INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        utr_id TEXT NOT NULL,
        account_id INTEGER NOT NULL,
        card_id INTEGER,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Other',
        amount REAL NOT NULL,
        is_credit INTEGER NOT NULL DEFAULT 0,
        timestamp INTEGER NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'UPI',
        status TEXT NOT NULL DEFAULT 'Success',
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE debts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        total_amount REAL NOT NULL DEFAULT 0,
        installment_amount REAL NOT NULL DEFAULT 0,
        paid_installments INTEGER NOT NULL DEFAULT 0,
        total_installments INTEGER NOT NULL DEFAULT 0,
        due_date INTEGER NOT NULL,
        frequency TEXT NOT NULL DEFAULT 'Monthly',
        linked_account_id INTEGER NOT NULL,
        accent_color INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_code TEXT NOT NULL,
        issued_date INTEGER NOT NULL,
        due_date INTEGER NOT NULL,
        auto_reminder_note TEXT NOT NULL DEFAULT '',
        from_name TEXT NOT NULL DEFAULT '',
        for_name TEXT NOT NULL DEFAULT '',
        line_items_json TEXT NOT NULL DEFAULT '[]',
        tax_percent REAL NOT NULL DEFAULT 0,
        total_amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'Pending',
        linked_transaction_id INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE deposits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        principal REAL NOT NULL DEFAULT 0,
        rate REAL NOT NULL DEFAULT 0,
        tenure_months INTEGER NOT NULL DEFAULT 0,
        start_date INTEGER NOT NULL,
        linked_account_id INTEGER NOT NULL,
        installments_paid INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE beneficiaries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        upi_id TEXT NOT NULL DEFAULT '',
        account_number TEXT NOT NULL DEFAULT '',
        ifsc TEXT NOT NULL DEFAULT '',
        avatar_color INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_timestamp ON transactions(timestamp)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_account ON transactions(account_id)',
    );
    await db.execute(
      'CREATE INDEX idx_cards_account ON cards(linked_account_id)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Fresh simulator: schema v1 is the baseline. Future migrations go here.
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  /// Deletes every row in every table (Sandbox "wipe all").
  Future<void> wipeAll() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('cards');
    await db.delete('savings_boxes');
    await db.delete('debts');
    await db.delete('invoices');
    await db.delete('deposits');
    await db.delete('beneficiaries');
    await db.delete('accounts');
  }

  // ==========================================================================
  // Accounts
  // ==========================================================================

  Future<int> insertAccount(BankAccount account) async {
    final db = await database;
    return db.insert('accounts', account.toMap()..remove('id'));
  }

  Future<List<BankAccount>> getAccounts() async {
    final db = await database;
    final rows = await db.query('accounts', orderBy: 'is_primary DESC, id ASC');
    return rows.map(BankAccount.fromMap).toList();
  }

  Future<BankAccount?> getAccountById(int id) async {
    final db = await database;
    final rows = await db.query('accounts', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return BankAccount.fromMap(rows.first);
  }

  Future<int> updateAccount(BankAccount account) async {
    final db = await database;
    return db.update(
      'accounts',
      account.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<int> deleteAccount(int id) async {
    final db = await database;
    return db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  /// Atomically adjusts a balance by [delta] (negative to debit).
  Future<void> updateAccountBalance(int id, double delta) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE accounts SET balance = balance + ? WHERE id = ?',
      [delta, id],
    );
  }

  Future<void> setPrimaryAccount(int id) async {
    final db = await database;
    await db.rawUpdate('UPDATE accounts SET is_primary = 0');
    await db.rawUpdate(
      'UPDATE accounts SET is_primary = 1 WHERE id = ?',
      [id],
    );
  }

  Future<double> totalBalance() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COALESCE(SUM(balance), 0) AS total FROM accounts');
    final value = rows.first['total'];
    return value is num ? value.toDouble() : 0.0;
  }

  // ==========================================================================
  // Savings boxes
  // ==========================================================================

  Future<int> insertBox(SavingsBox box) async {
    final db = await database;
    return db.insert('savings_boxes', box.toMap()..remove('id'));
  }

  Future<List<SavingsBox>> getBoxes() async {
    final db = await database;
    final rows = await db.query('savings_boxes', orderBy: 'id ASC');
    return rows.map(SavingsBox.fromMap).toList();
  }

  Future<SavingsBox?> getBoxById(int id) async {
    final db = await database;
    final rows = await db.query('savings_boxes', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return SavingsBox.fromMap(rows.first);
  }

  Future<int> updateBox(SavingsBox box) async {
    final db = await database;
    return db.update(
      'savings_boxes',
      box.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [box.id],
    );
  }

  Future<int> deleteBox(int id) async {
    final db = await database;
    return db.delete('savings_boxes', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================================================
  // Cards
  // ==========================================================================

  Future<int> insertCard(VirtualCard card) async {
    final db = await database;
    return db.insert('cards', card.toMap()..remove('id'));
  }

  Future<List<VirtualCard>> getCards() async {
    final db = await database;
    final rows = await db.query('cards', orderBy: 'id ASC');
    return rows.map(VirtualCard.fromMap).toList();
  }

  Future<List<VirtualCard>> getCardsByAccount(int accountId) async {
    final db = await database;
    final rows = await db.query(
      'cards',
      where: 'linked_account_id = ?',
      whereArgs: [accountId],
      orderBy: 'id ASC',
    );
    return rows.map(VirtualCard.fromMap).toList();
  }

  Future<VirtualCard?> getCardById(int id) async {
    final db = await database;
    final rows = await db.query('cards', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return VirtualCard.fromMap(rows.first);
  }

  Future<int> updateCard(VirtualCard card) async {
    final db = await database;
    return db.update(
      'cards',
      card.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  Future<int> deleteCard(int id) async {
    final db = await database;
    return db.delete('cards', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================================================
  // Transactions
  // ==========================================================================

  Future<int> insertTransaction(BankTransaction transaction) async {
    final db = await database;
    return db.insert('transactions', transaction.toMap()..remove('id'));
  }

  Future<List<BankTransaction>> getTransactions({
    int? accountId,
    int limit = 500,
    int offset = 0,
  }) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: accountId == null ? null : 'account_id = ?',
      whereArgs: accountId == null ? null : [accountId],
      orderBy: 'timestamp DESC, id DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(BankTransaction.fromMap).toList();
  }

  Future<BankTransaction?> getTransactionById(int id) async {
    final db = await database;
    final rows = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return BankTransaction.fromMap(rows.first);
  }

  Future<int> updateTransaction(BankTransaction transaction) async {
    final db = await database;
    return db.update(
      'transactions',
      transaction.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Debit transactions inside [startMs, endMs] (inclusive), newest first.
  Future<List<BankTransaction>> getDebitsBetween(int startMs, int endMs) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: 'is_credit = 0 AND timestamp >= ? AND timestamp <= ?',
      whereArgs: [startMs, endMs],
      orderBy: 'timestamp DESC',
    );
    return rows.map(BankTransaction.fromMap).toList();
  }

  /// Credit transactions inside [startMs, endMs] (inclusive), newest first.
  Future<List<BankTransaction>> getCreditsBetween(int startMs, int endMs) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: 'is_credit = 1 AND timestamp >= ? AND timestamp <= ?',
      whereArgs: [startMs, endMs],
      orderBy: 'timestamp DESC',
    );
    return rows.map(BankTransaction.fromMap).toList();
  }

  /// Total debits for a single category inside a range.
  Future<double> sumDebitsByCategoryBetween(
    String category,
    int startMs,
    int endMs,
  ) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions '
      'WHERE is_credit = 0 AND category = ? AND timestamp >= ? AND timestamp <= ?',
      [category, startMs, endMs],
    );
    final value = rows.first['total'];
    return value is num ? value.toDouble() : 0.0;
  }

  // ==========================================================================
  // Debts
  // ==========================================================================

  Future<int> insertDebt(DebtItem debt) async {
    final db = await database;
    return db.insert('debts', debt.toMap()..remove('id'));
  }

  Future<List<DebtItem>> getDebts() async {
    final db = await database;
    final rows = await db.query('debts', orderBy: 'due_date ASC');
    return rows.map(DebtItem.fromMap).toList();
  }

  Future<DebtItem?> getDebtById(int id) async {
    final db = await database;
    final rows = await db.query('debts', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return DebtItem.fromMap(rows.first);
  }

  Future<int> updateDebt(DebtItem debt) async {
    final db = await database;
    return db.update(
      'debts',
      debt.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [debt.id],
    );
  }

  Future<int> deleteDebt(int id) async {
    final db = await database;
    return db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================================================
  // Invoices
  // ==========================================================================

  Future<int> insertInvoice(InvoiceItem invoice) async {
    final db = await database;
    return db.insert('invoices', invoice.toMap()..remove('id'));
  }

  Future<List<InvoiceItem>> getInvoices() async {
    final db = await database;
    final rows = await db.query('invoices', orderBy: 'issued_date DESC');
    return rows.map(InvoiceItem.fromMap).toList();
  }

  Future<InvoiceItem?> getInvoiceById(int id) async {
    final db = await database;
    final rows = await db.query('invoices', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return InvoiceItem.fromMap(rows.first);
  }

  Future<int> updateInvoice(InvoiceItem invoice) async {
    final db = await database;
    return db.update(
      'invoices',
      invoice.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [invoice.id],
    );
  }

  Future<int> deleteInvoice(int id) async {
    final db = await database;
    return db.delete('invoices', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<InvoiceItem>> getPendingInvoices() async {
    final db = await database;
    final rows = await db.query(
      'invoices',
      where: 'status = ?',
      whereArgs: ['Pending'],
      orderBy: 'due_date ASC',
    );
    return rows.map(InvoiceItem.fromMap).toList();
  }

  // ==========================================================================
  // Deposits
  // ==========================================================================

  Future<int> insertDeposit(DepositPlan deposit) async {
    final db = await database;
    return db.insert('deposits', deposit.toMap()..remove('id'));
  }

  Future<List<DepositPlan>> getDeposits() async {
    final db = await database;
    final rows = await db.query('deposits', orderBy: 'start_date DESC');
    return rows.map(DepositPlan.fromMap).toList();
  }

  Future<DepositPlan?> getDepositById(int id) async {
    final db = await database;
    final rows = await db.query('deposits', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return DepositPlan.fromMap(rows.first);
  }

  Future<int> updateDeposit(DepositPlan deposit) async {
    final db = await database;
    return db.update(
      'deposits',
      deposit.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [deposit.id],
    );
  }

  Future<int> deleteDeposit(int id) async {
    final db = await database;
    return db.delete('deposits', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================================================
  // Beneficiaries
  // ==========================================================================

  Future<int> insertBeneficiary(Beneficiary beneficiary) async {
    final db = await database;
    return db.insert('beneficiaries', beneficiary.toMap()..remove('id'));
  }

  Future<List<Beneficiary>> getBeneficiaries() async {
    final db = await database;
    final rows = await db.query('beneficiaries', orderBy: 'name ASC');
    return rows.map(Beneficiary.fromMap).toList();
  }

  Future<Beneficiary?> getBeneficiaryById(int id) async {
    final db = await database;
    final rows = await db.query('beneficiaries', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Beneficiary.fromMap(rows.first);
  }

  Future<int> updateBeneficiary(Beneficiary beneficiary) async {
    final db = await database;
    return db.update(
      'beneficiaries',
      beneficiary.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [beneficiary.id],
    );
  }

  Future<int> deleteBeneficiary(int id) async {
    final db = await database;
    return db.delete('beneficiaries', where: 'id = ?', whereArgs: [id]);
  }
}

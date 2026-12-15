import 'package:flutter_test/flutter_test.dart';
import 'package:vaulta/core/database/db_helper.dart';
import 'package:vaulta/features/cards/card_repository.dart';
import 'package:vaulta/models/bank_account.dart';
import 'package:vaulta/models/virtual_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DbHelper db;
  late BankAccount savings;
  late VirtualCard credit;
  setUp(() async {
    sqfliteFfiInit();
    final factory = databaseFactoryFfi;
    final path = '${await factory.getDatabasesPath()}/virtual_cards_test.db';
    await factory.deleteDatabase(path);
    db = DbHelper(factory: factory, databasePath: path);
    savings = const BankAccount(id: 'savings', name: 'Everyday', accountNumber: '1111', currency: 'INR', balanceMinor: 900000, type: 'Savings');
    credit = const VirtualCard(id: 'credit', accountId: 'savings', label: 'Rewards', lastFour: '8910', status: 'active', cardNumber: '4532123412348910', cardholderName: 'TEST USER', expiryMonth: 8, expiryYear: 2030, cvv: '321', network: 'Visa', cardType: 'Credit', finish: 'Royal Gradient', creditLimitMinor: 500000, usedBalanceMinor: 125000);
    await db.insert('accounts', savings.toMap());
    await db.insert('cards', credit.toMap());
  });
  tearDown(() async {
    await db.close();
    await databaseFactoryFfi.deleteDatabase('${await databaseFactoryFfi.getDatabasesPath()}/virtual_cards_test.db');
  });

  test('card model persists controls and sensitive demo fields through SQLite mapping', () async {
    final restored = VirtualCard.fromMap((await db.all('cards')).single);
    expect(restored.cardNumber, credit.cardNumber);
    expect(restored.cvv, '321');
    expect(restored.expiry, '08/30');
    expect(restored.finish, 'Royal Gradient');
    expect(restored.availableLimitMinor, 375000);
    final changed = restored.copyWith(frozen: true, onlineLimitMinor: 230000, internationalEnabled: true, pin: '2468');
    await db.update('cards', changed.id, changed.toMap());
    final saved = VirtualCard.fromMap((await db.all('cards')).single);
    expect(saved.frozen, isTrue);
    expect(saved.onlineLimitMinor, 230000);
    expect(saved.internationalEnabled, isTrue);
    expect(saved.pin, '2468');
  });

  test('credit bill atomically deducts from savings, clears due and adds debit ledger row', () async {
    await commitCreditCardBill(db, card: credit, paymentAccount: savings);
    final account = BankAccount.fromMap((await db.all('accounts')).single);
    final card = VirtualCard.fromMap((await db.all('cards')).single);
    final transaction = (await db.all('transactions')).single;
    expect(account.balanceMinor, 775000);
    expect(card.usedBalanceMinor, 0);
    expect(transaction['type'], 'debit');
    expect(transaction['amount_minor'], 125000);
    expect(transaction['description'], contains('Rewards'));
  });

  test('frozen card or insufficient funds leave due and balance untouched', () async {
    final frozen = credit.copyWith(frozen: true, status: 'frozen');
    await db.update('cards', frozen.id, frozen.toMap());
    await expectLater(commitCreditCardBill(db, card: frozen, paymentAccount: savings), throwsStateError);
    final active = frozen.copyWith(frozen: false, status: 'active');
    await db.update('cards', active.id, active.toMap());
    const poor = BankAccount(id: 'savings', name: 'Everyday', accountNumber: '1111', currency: 'INR', balanceMinor: 1000, type: 'Savings');
    await db.update('accounts', poor.id, poor.toMap());
    await expectLater(commitCreditCardBill(db, card: active, paymentAccount: poor), throwsStateError);
    expect(BankAccount.fromMap((await db.all('accounts')).single).balanceMinor, 1000);
    expect(VirtualCard.fromMap((await db.all('cards')).single).usedBalanceMinor, 125000);
    expect(await db.all('transactions'), isEmpty);
  });
  test('SQLite v2 cards migrate to the extended v3 schema without dropping records', () async {
    final factory = databaseFactoryFfi;
    final path = '${await factory.getDatabasesPath()}/virtual_cards_v2_migration.db';
    await factory.deleteDatabase(path);
    final old = await factory.openDatabase(path, options: OpenDatabaseOptions(
      version: 2,
      onCreate: (database, version) async {
        await database.execute("CREATE TABLE accounts (id TEXT PRIMARY KEY, name TEXT NOT NULL, account_number TEXT NOT NULL, currency TEXT NOT NULL, balance_minor INTEGER NOT NULL, type TEXT NOT NULL DEFAULT 'Savings', ifsc TEXT NOT NULL DEFAULT '')");
        await database.execute("CREATE TABLE cards (id TEXT PRIMARY KEY, account_id TEXT NOT NULL, label TEXT NOT NULL, last_four TEXT NOT NULL, status TEXT NOT NULL)");
        await database.execute("CREATE TABLE transactions (id TEXT PRIMARY KEY, account_id TEXT NOT NULL, description TEXT NOT NULL, amount_minor INTEGER NOT NULL, type TEXT NOT NULL, created_at TEXT NOT NULL)");
        await database.execute("CREATE TABLE beneficiaries (id TEXT PRIMARY KEY, name TEXT NOT NULL, account_number TEXT NOT NULL, bank_name TEXT NOT NULL, routing_code TEXT NOT NULL)");
        await database.execute("CREATE TABLE deposits (id TEXT PRIMARY KEY, account_id TEXT NOT NULL, type TEXT NOT NULL, principal_minor INTEGER NOT NULL, interest_rate REAL NOT NULL, maturity_date TEXT NOT NULL)");
        await database.insert('accounts', {'id': 'old-account', 'name': 'Main', 'account_number': '1234', 'currency': 'INR', 'balance_minor': 50000});
        await database.insert('cards', {'id': 'old-card', 'account_id': 'old-account', 'label': 'Legacy', 'last_four': '2468', 'status': 'active'});
      },
    ));
    await old.close();
    final migrated = DbHelper(factory: factory, databasePath: path);
    final restored = VirtualCard.fromMap((await migrated.all('cards')).single);
    expect(restored.label, 'Legacy');
    expect(restored.lastFour, '2468');
    expect(restored.cardNumber, '4532000000002468');
    expect(restored.frozen, isFalse);
    await migrated.close();
    await factory.deleteDatabase(path);
  });

}

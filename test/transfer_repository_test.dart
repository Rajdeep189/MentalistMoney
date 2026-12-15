import 'package:flutter_test/flutter_test.dart';
import 'package:moneyman/core/database/db_helper.dart';
import 'package:moneyman/features/transfer/transfer_repository.dart';
import 'package:moneyman/models/bank_account.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DbHelper db;
  late BankAccount from;
  late BankAccount to;
  setUp(() async {
    sqfliteFfiInit();
    final factory = databaseFactoryFfi;
    final path = '${await factory.getDatabasesPath()}/transfer_test.db';
    await factory.deleteDatabase(path);
    db = DbHelper(factory: factory, databasePath: path);
    from = const BankAccount(id: 'from', name: 'Everyday', accountNumber: '1001', currency: 'INR', balanceMinor: 10000);
    to = const BankAccount(id: 'to', name: 'Savings', accountNumber: '1002', currency: 'INR', balanceMinor: 2500);
    await db.insert('accounts', from.toMap());
    await db.insert('accounts', to.toMap());
  });
  tearDown(() async { await db.close(); await databaseFactoryFfi.deleteDatabase('${await databaseFactoryFfi.getDatabasesPath()}/transfer_test.db'); });

  test('self transfer atomically updates both balances and both ledger sides', () async {
    await commitDemoTransfer(db, allowOverdraft: false, source: from, destination: to, amountMinor: 3750, description: 'Own account transfer', reference: '123456789012', credit: false);
    final accounts = (await db.all('accounts')).map(BankAccount.fromMap).toList();
    expect(accounts.firstWhere((a) => a.id == 'from').balanceMinor, 6250);
    expect(accounts.firstWhere((a) => a.id == 'to').balanceMinor, 6250);
    final rows = await db.all('transactions');
    expect(rows, hasLength(2));
    expect(rows.map((r) => r['type']).toSet(), {'debit', 'credit'});
    expect(rows.every((r) => r['amount_minor'] == 3750), isTrue);
  });

  test('insufficient funds leave account and ledger unchanged unless overdraft enabled', () async {
    await expectLater(commitDemoTransfer(db, allowOverdraft: false, source: from, amountMinor: 12000, description: 'UPI payment', reference: '123456789012', credit: false), throwsStateError);
    expect(BankAccount.fromMap((await db.all('accounts')).first).balanceMinor, 10000);
    expect(await db.all('transactions'), isEmpty);
    await commitDemoTransfer(db, allowOverdraft: true, source: from, amountMinor: 12000, description: 'UPI payment', reference: '123456789013', credit: false);
    expect(BankAccount.fromMap((await db.all('accounts')).first).balanceMinor, -2000);
    expect(await db.all('transactions'), hasLength(1));
  });

  test('incoming simulator credit writes positive account balance and credit row', () async {
    await commitDemoTransfer(db, allowOverdraft: false, source: to, amountMinor: 180000, description: 'Incoming Salary', reference: '987654321012', credit: true);
    expect(BankAccount.fromMap((await db.all('accounts')).firstWhere((r) => r['id'] == 'to')).balanceMinor, 182500);
    final tx = (await db.all('transactions')).single;
    expect(tx['type'], 'credit');
    expect(tx['amount_minor'], 180000);
  });
}

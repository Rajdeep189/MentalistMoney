import 'package:flutter_test/flutter_test.dart';
import 'package:moneyman/core/database/db_helper.dart';
import 'package:moneyman/core/database/local_prefs.dart';
import 'package:moneyman/core/theme/theme_controller.dart';
import 'package:moneyman/core/utils/currency_formatter.dart';
import 'package:moneyman/models/bank_account.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('currency formats Indian and international grouping', () {
    expect(const CurrencyFormatter(AppCurrency.inr).format(1245890.5), '₹12,45,890.50');
    expect(const CurrencyFormatter(AppCurrency.usd).format(1245890.5), r'$1,245,890.50');
    expect(const CurrencyFormatter(AppCurrency.eur).format(1234.5), '€1,234.50');
    expect(const CurrencyFormatter(AppCurrency.gbp).format(1234.5), '£1,234.50');
  });

  test('appearance preferences survive controller recreation', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await LocalPrefs.open();
    final first = ThemeController(prefs);
    await first.setStyle(BankStyle.obsidianGlass);
    await first.setAccent(BankAccent.tealCyan);
    await first.setBankName('Demo Bank');
    await first.setCurrency(AppCurrency.gbp);
    final second = ThemeController(prefs);
    expect(second.state.style, BankStyle.obsidianGlass);
    expect(second.state.accent, BankAccent.tealCyan);
    expect(second.state.bankName, 'Demo Bank');
    expect(second.state.currency, AppCurrency.gbp);
    first.dispose();
    second.dispose();
  });

  test('SQLite writes and foreign key cascades persist across reopen', () async {
    sqfliteFfiInit();
    final factory = databaseFactoryFfi;
    final path = '${await factory.getDatabasesPath()}/simulator_test.db';
    await factory.deleteDatabase(path);
    final db = DbHelper(factory: factory, databasePath: path);
    const account = BankAccount(id: 'a', name: 'Demo', accountNumber: '1234', currency: 'INR', balanceMinor: 12345);
    await db.insert('accounts', account.toMap());
    await db.insert('transactions', {'id': 't', 'account_id': 'a', 'description': 'Demo', 'amount_minor': 100, 'type': 'credit', 'created_at': '2026-01-01'});
    await db.update('accounts', 'a', account.copyWith(balanceMinor: 12445).toMap());
    await db.close();
    final reopened = DbHelper(factory: factory, databasePath: path);
    expect(BankAccount.fromMap((await reopened.all('accounts')).single).balanceMinor, 12445);
    expect((await reopened.all('transactions')).length, 1);
    await reopened.delete('accounts', 'a');
    expect(await reopened.all('transactions'), isEmpty);
    await reopened.close();
    await factory.deleteDatabase(path);
  });
}

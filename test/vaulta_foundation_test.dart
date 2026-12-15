import 'package:flutter_test/flutter_test.dart';
import 'package:vaulta/core/database/db_helper.dart';
import 'package:vaulta/core/utils/currency_formatter.dart';
import 'package:vaulta/models/bank_account.dart';
import 'package:vaulta/models/debt_item.dart';
import 'package:vaulta/models/invoice_item.dart';
import 'package:vaulta/models/savings_box.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DbHelper db;
  late String path;

  setUp(() async {
    sqfliteFfiInit();
    final factory = databaseFactoryFfi;
    path = '${await factory.getDatabasesPath()}/vaulta_foundation_test.db';
    await factory.deleteDatabase(path);
    db = DbHelper(factory: factory, databasePath: path);
  });

  tearDown(() async {
    await db.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });

  test('fresh database has no seeded personal financial data', () async {
    expect(await db.all('accounts'), isEmpty);
    expect(await db.all('savings_boxes'), isEmpty);
    expect(await db.all('transactions'), isEmpty);
    expect(await db.all('cards'), isEmpty);
    expect(await db.all('debts'), isEmpty);
    expect(await db.all('invoices'), isEmpty);
  });

  test('handwritten models persist and restore linked local records', () async {
    const account = BankAccount(
      id: 'account-1',
      name: 'My account',
      accountNumber: '1234',
      currency: 'INR',
      balanceMinor: 540000000,
      isPrimary: true,
    );
    await db.saveAccount(account);

    const box = SavingsBox(
      id: 'box-1',
      name: 'Emergency fund',
      targetAmount: 1000000,
      savedAmount: 125000,
      linkedAccountId: 'account-1',
    );
    await db.saveSavingsBox(box);
    final storedBox = SavingsBox.fromMap((await db.all('savings_boxes')).single);
    expect(storedBox.name, box.name);
    expect(storedBox.progress, 0.125);
    expect(storedBox.linkedAccountId, account.id);

    final debt = DebtItem(
      id: 'debt-1',
      title: 'Laptop',
      totalAmount: 300000,
      installmentAmount: 25000,
      paidInstallments: 2,
      totalInstallments: 12,
      dueDate: DateTime.utc(2026, 12, 31),
      frequency: 'Monthly',
      linkedAccountId: 'account-1',
    );
    await db.saveDebt(debt);
    expect(DebtItem.fromMap((await db.all('debts')).single).remainingInstallments, 10);

    final invoice = InvoiceItem(
      id: 'invoice-1',
      invoiceCode: 'INV-0001',
      issuedDate: DateTime.utc(2026, 12, 1),
      dueDate: DateTime.utc(2026, 12, 15),
      fromName: 'Me',
      forName: 'Client',
      lineItems: [InvoiceLineItem(description: 'Design', quantity: 2, unitAmount: 5000)],
      taxPercent: 18,
      totalAmount: 11800,
      status: 'Pending',
    );
    await db.saveInvoice(invoice);
    final restoredInvoice = InvoiceItem.fromMap((await db.all('invoices')).single);
    expect(restoredInvoice.invoiceCode, invoice.invoiceCode);
    expect(restoredInvoice.lineItems.single.totalAmount, 10000);
    expect(restoredInvoice.totalAmount, 11800);
  });

  test('currency formatter supports Indian grouping and NGN', () {
    expect(const CurrencyFormatter(AppCurrency.inr).format(5400000), '₹54,00,000.00');
    expect(const CurrencyFormatter(AppCurrency.ngn).format(1234.5), contains('₦'));
  });
}

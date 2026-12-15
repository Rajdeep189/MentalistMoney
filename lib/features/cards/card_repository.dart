import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/db_helper.dart';
import '../../core/utils/id_generator.dart';
import '../../models/bank_account.dart';
import '../../models/bank_transaction.dart';
import '../../models/virtual_card.dart';
import '../../providers/bank_providers.dart';

String createDemoCardNumber(String network, String lastFour) {
  final prefix = switch (network) {'Mastercard' => '5269', 'RuPay' => '6074', _ => '4532'};
  final random = Random.secure();
  final middle = List.generate(8, (_) => random.nextInt(10)).join();
  return '$prefix$middle$lastFour';
}
String createDemoCvv() => List.generate(3, (_) => Random.secure().nextInt(10)).join();

Future<void> payCreditCardBill(WidgetRef ref, {required VirtualCard card, required BankAccount paymentAccount}) async {
  if (!card.isCredit) throw StateError('Only credit cards have a payable due');
  if (card.frozen) throw StateError('Unfreeze the card before paying its bill');
  final helper = ref.read(bankDatabaseProvider);
  await commitCreditCardBill(helper, card: card, paymentAccount: paymentAccount);
  await ref.read(virtualCardsProvider.notifier).reload();
  await ref.read(bankAccountsProvider.notifier).reload();
  await ref.read(bankTransactionsProvider.notifier).reload();
}

Future<void> commitCreditCardBill(DbHelper helper, {required VirtualCard card, required BankAccount paymentAccount}) async {
  final db = await helper.database;
  await db.transaction((txn) async {
    final cardRows = await txn.query('cards', where: 'id = ?', whereArgs: [card.id]);
    if (cardRows.isEmpty) throw StateError('Card no longer exists');
    final currentCard = VirtualCard.fromMap(cardRows.single);
    if (currentCard.frozen) throw StateError('Unfreeze the card before paying its bill');
    if (!currentCard.isCredit) throw StateError('Only credit cards have a payable due');
    final due = currentCard.usedBalanceMinor;
    if (due <= 0) throw StateError('There is no current due to pay');
    final accountRows = await txn.query('accounts', where: 'id = ?', whereArgs: [paymentAccount.id]);
    if (accountRows.isEmpty) throw StateError('Payment account no longer exists');
    final account = BankAccount.fromMap(accountRows.single);
    if (!['Savings', 'Current'].contains(account.type)) throw StateError('Choose a Savings or Current account');
    final linkedRows = await txn.query('accounts', where: 'id = ?', whereArgs: [currentCard.accountId]);
    if (linkedRows.isNotEmpty && linkedRows.single['currency'] != account.currency) throw StateError('Use an account with the card currency');
    if (account.balanceMinor < due) throw StateError('Insufficient balance');
    final nextBalance = account.balanceMinor - due;
    await txn.update('accounts', {'balance_minor': nextBalance, 'balance': nextBalance}, where: 'id = ?', whereArgs: [account.id]);
    await txn.update('cards', {'used_balance_minor': 0}, where: 'id = ?', whereArgs: [card.id]);
    await txn.insert('transactions', BankTransaction(
      id: IdGenerator.create(),
      accountId: account.id,
      description: 'Credit card bill · ${currentCard.label}',
      amountMinor: due,
      type: 'debit',
      createdAt: DateTime.now().toIso8601String(),
    ).toMap());
  });
}

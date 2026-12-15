import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/db_helper.dart';
import '../../models/bank_account.dart';
import '../../models/bank_transaction.dart';
import '../../providers/bank_providers.dart';
import '../../providers/session_provider.dart';
import '../../core/utils/id_generator.dart';

class DemoBeneficiary {
  const DemoBeneficiary({required this.id, required this.name, required this.accountNumber, required this.bankName, required this.routingCode});
  final String id, name, accountNumber, bankName, routingCode;
  bool get isUpi => routingCode.startsWith('UPI:');
  String get upiId => isUpi ? routingCode.substring(4) : '';
  factory DemoBeneficiary.fromMap(Map<String, Object?> map) => DemoBeneficiary(id: map['id'] as String, name: map['name'] as String, accountNumber: map['account_number'] as String, bankName: map['bank_name'] as String, routingCode: map['routing_code'] as String);
  Map<String, Object?> toMap() => {'id': id, 'name': name, 'account_number': accountNumber, 'bank_name': bankName, 'routing_code': routingCode};
}

Future<List<DemoBeneficiary>> loadBeneficiaries(WidgetRef ref) async => (await ref.read(bankDatabaseProvider).all('beneficiaries')).map(DemoBeneficiary.fromMap).toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
Future<void> saveBeneficiary(WidgetRef ref, DemoBeneficiary person) async {
  final db = ref.read(bankDatabaseProvider);
  final updated = await db.update('beneficiaries', person.id, person.toMap());
  if (updated == 0) await db.insert('beneficiaries', person.toMap());
}
Future<void> deleteBeneficiary(WidgetRef ref, String id) => ref.read(bankDatabaseProvider).delete('beneficiaries', id).then((_) {});

/// Debit, credit, and ledger rows commit together; no network/API is involved.
Future<void> executeDemoTransfer(WidgetRef ref, {required BankAccount source, BankAccount? destination, required int amountMinor, required String description, required String reference, required bool credit}) async {
  final helper = ref.read(bankDatabaseProvider);
  await commitDemoTransfer(helper, allowOverdraft: ref.read(sessionProvider).allowOverdraft, source: source, destination: destination, amountMinor: amountMinor, description: description, reference: reference, credit: credit);
  await ref.read(bankAccountsProvider.notifier).reload();
  await ref.read(bankTransactionsProvider.notifier).reload();
}

Future<void> commitDemoTransfer(DbHelper helper, {required bool allowOverdraft, required BankAccount source, BankAccount? destination, required int amountMinor, required String description, required String reference, required bool credit}) async {
  final db = await helper.database;
  await db.transaction((txn) async {
    final rows = await txn.query('accounts', where: 'id = ?', whereArgs: [source.id]);
    if (rows.isEmpty) throw StateError('Source account no longer exists');
    final balance = rows.single['balance_minor'] as int;
    if (!credit && !allowOverdraft && balance < amountMinor) throw StateError('Insufficient funds');
    final now = DateTime.now().toIso8601String();
    if (destination != null) {
      if (destination.id == source.id || destination.currency != source.currency) throw StateError('Invalid destination');
      final toRows = await txn.query('accounts', where: 'id = ?', whereArgs: [destination.id]);
      if (toRows.isEmpty) throw StateError('Destination account no longer exists');
      await txn.rawUpdate('UPDATE accounts SET balance_minor = balance_minor - ?, balance = balance - ? WHERE id = ?', [amountMinor, amountMinor, source.id]);
      await txn.rawUpdate('UPDATE accounts SET balance_minor = balance_minor + ?, balance = balance + ? WHERE id = ?', [amountMinor, amountMinor, destination.id]);
      await txn.insert('transactions', BankTransaction(id: IdGenerator.create(), accountId: source.id, description: '$description · Ref $reference', amountMinor: amountMinor, type: 'debit', createdAt: now).toMap());
      await txn.insert('transactions', BankTransaction(id: IdGenerator.create(), accountId: destination.id, description: '$description · Ref $reference', amountMinor: amountMinor, type: 'credit', createdAt: now).toMap());
    } else {
      final next = balance + (credit ? amountMinor : -amountMinor);
      await txn.update('accounts', {'balance_minor': next, 'balance': next}, where: 'id = ?', whereArgs: [source.id]);
      await txn.insert('transactions', BankTransaction(id: IdGenerator.create(), accountId: source.id, description: '$description · Ref $reference', amountMinor: amountMinor, type: credit ? 'credit' : 'debit', createdAt: now).toMap());
    }
  });
}

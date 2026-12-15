import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/deposit_plan.dart';

class DepositsNotifier extends StateNotifier<List<DepositPlan>> {
  DepositsNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getDeposits();
  }

  Future<DepositPlan> add(DepositPlan deposit) async {
    final id = await DbHelper.instance.insertDeposit(deposit);
    final created = deposit.copyWith(id: id);
    state = [created, ...state];
    return created;
  }

  Future<void> update(DepositPlan deposit) async {
    await DbHelper.instance.updateDeposit(deposit);
    state = [
      for (final item in state) item.id == deposit.id ? deposit : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteDeposit(id);
    state = state.where((item) => item.id != id).toList();
  }
}

final depositsProvider =
    StateNotifierProvider<DepositsNotifier, List<DepositPlan>>(
  (ref) => DepositsNotifier(),
);

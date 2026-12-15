import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/savings_box.dart';

class BoxesNotifier extends StateNotifier<List<SavingsBox>> {
  BoxesNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getBoxes();
  }

  Future<SavingsBox> add(SavingsBox box) async {
    final id = await DbHelper.instance.insertBox(box);
    final created = box.copyWith(id: id);
    state = [...state, created];
    return created;
  }

  Future<void> update(SavingsBox box) async {
    await DbHelper.instance.updateBox(box);
    state = [
      for (final item in state) item.id == box.id ? box : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteBox(id);
    state = state.where((item) => item.id != id).toList();
  }

  Future<void> addFunds(int id, double amount) async {
    final box = state.firstWhere((b) => b.id == id);
    await update(box.copyWith(savedAmount: box.savedAmount + amount));
  }
}

final boxesProvider =
    StateNotifierProvider<BoxesNotifier, List<SavingsBox>>(
  (ref) => BoxesNotifier(),
);

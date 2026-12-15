import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/virtual_card.dart';

class CardsNotifier extends StateNotifier<List<VirtualCard>> {
  CardsNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getCards();
  }

  Future<VirtualCard> add(VirtualCard card) async {
    final id = await DbHelper.instance.insertCard(card);
    final created = card.copyWith(id: id);
    state = [...state, created];
    return created;
  }

  Future<void> update(VirtualCard card) async {
    await DbHelper.instance.updateCard(card);
    state = [
      for (final item in state) item.id == card.id ? card : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteCard(id);
    state = state.where((item) => item.id != id).toList();
  }

  Future<void> setFrozen(int id, bool frozen) async {
    final card = state.firstWhere((c) => c.id == id);
    await update(card.copyWith(isFrozen: frozen));
  }

  Future<void> changePin(int id, String pin) async {
    final card = state.firstWhere((c) => c.id == id);
    await update(card.copyWith(pin: pin));
  }

  Future<void> setWifiLimit(int id, double limit) async {
    final card = state.firstWhere((c) => c.id == id);
    await update(card.copyWith(wifiLimit: limit));
  }

  Future<void> cycleStyle(int id) async {
    final card = state.firstWhere((c) => c.id == id);
    await update(card.copyWith(stylePreset: (card.stylePreset + 1) % 4));
  }
}

final cardsProvider =
    StateNotifierProvider<CardsNotifier, List<VirtualCard>>(
  (ref) => CardsNotifier(),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/player.dart';

class PlayersNotifier extends StateNotifier<List<Player>> {
  PlayersNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getPlayers();
  }

  Future<Player> add(Player player) async {
    final id = await DbHelper.instance.insertPlayer(player);
    final created = player.copyWith(id: id);
    state = [...state, created];
    return created;
  }

  Future<void> update(Player player) async {
    await DbHelper.instance.updatePlayer(player);
    state = [
      for (final item in state) item.id == player.id ? player : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deletePlayer(id);
    state = state.where((item) => item.id != id).toList();
  }
}

final playersProvider = StateNotifierProvider<PlayersNotifier, List<Player>>(
  (ref) => PlayersNotifier(),
);

/// Players of one team.
final teamPlayersProvider = Provider.family<List<Player>, int>((ref, teamId) {
  final players = ref.watch(playersProvider);
  final result = players.where((p) => p.teamId == teamId).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
});

final playerByIdProvider = Provider.family<Player?, int>((ref, id) {
  for (final player in ref.watch(playersProvider)) {
    if (player.id == id) return player;
  }
  return null;
});

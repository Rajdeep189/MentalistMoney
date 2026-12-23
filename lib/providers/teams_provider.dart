import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../models/team.dart';

class TeamsNotifier extends StateNotifier<List<Team>> {
  TeamsNotifier() : super([]) {
    refresh();
  }

  Future<void> refresh() async {
    state = await DbHelper.instance.getTeams();
  }

  Future<Team> add(Team team) async {
    final id = await DbHelper.instance.insertTeam(team);
    final created = team.copyWith(id: id);
    state = [...state, created]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return created;
  }

  Future<void> update(Team team) async {
    await DbHelper.instance.updateTeam(team);
    state = [
      for (final item in state) item.id == team.id ? team : item,
    ];
  }

  Future<void> remove(int id) async {
    await DbHelper.instance.deleteTeam(id);
    state = state.where((item) => item.id != id).toList();
  }
}

final teamsProvider = StateNotifierProvider<TeamsNotifier, List<Team>>(
  (ref) => TeamsNotifier(),
);

final teamByIdProvider = Provider.family<Team?, int>((ref, id) {
  for (final team in ref.watch(teamsProvider)) {
    if (team.id == id) return team;
  }
  return null;
});

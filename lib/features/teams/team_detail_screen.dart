import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/formatters.dart';

import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../models/player.dart';
import '../../models/team.dart';
import '../../providers/players_provider.dart';
import '../../providers/teams_provider.dart';
import 'teams_screen.dart';

/// Team detail: squad grouped by role with search + quick add/edit.
class TeamDetailScreen extends ConsumerStatefulWidget {
  final int teamId;

  const TeamDetailScreen({super.key, required this.teamId});

  @override
  ConsumerState<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends ConsumerState<TeamDetailScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teams = ref.watch(teamsProvider);
    final players = ref.watch(teamPlayersProvider(widget.teamId));
    final team =
        teams.where((t) => t.id == widget.teamId).toList();

    if (team.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Team')),
        body: const EmptyState(
          icon: Icons.groups_outlined,
          title: 'Team not found',
          subtitle: 'It may have been deleted.',
        ),
      );
    }
    final t = team.first;

    final filtered = players
        .where((player) =>
            _query.isEmpty ||
            player.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    // Group by role.
    final groups = <PlayerRole, List<Player>>{};
    for (final player in filtered) {
      groups.putIfAbsent(player.role, () => []).add(player);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showTeamEditor(context, ref, t),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: t.teamColor,
                  child: Text(
                    t.initials,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        '${players.length} players · ${t.shortCode}',
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search players…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          if (players.isEmpty)
            EmptyState(
              icon: Icons.person_add_alt_1_rounded,
              title: 'No players yet',
              subtitle: 'Add your squad members to start scoring.',
              actionLabel: 'Add player',
              onAction: () => _editPlayer(context, null, t),
            )
          else
            for (final role in PlayerRole.values)
              if ((groups[role] ?? const []).isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                  child: Row(
                    children: [
                      Icon(role.icon, size: 15, color: scheme.primary),
                      const SizedBox(width: 7),
                      Text(
                        '${role.label}s',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurfaceVariant,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final player in groups[role]!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      animate: false,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      onTap: () {
                        Haptics.light();
                        context.push('/player/${player.id}');
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor:
                                t.teamColor.withValues(alpha: 0.2),
                            child: Text(
                              player.initials,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: t.teamColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              player.name,
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (player.jersey > 0)
                            Text(
                              '#${player.jersey}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            onPressed: () =>
                                _editPlayer(context, player, t),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editPlayer(context, null, t),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add player'),
      ),
    );
  }

  void _editPlayer(BuildContext context, Player? existing, Team team) {
    showPlayerEditor(context, ref, existing, team.id!);
  }
}

/// Bottom-sheet player editor.
void showPlayerEditor(
    BuildContext context, WidgetRef ref, Player? existing, int teamId) {
  final nameController = TextEditingController(text: existing?.name ?? '');
  final jerseyController =
      TextEditingController(text: existing?.jersey == 0 ? '' : '${existing?.jersey ?? ''}');
  PlayerRole role = existing?.role ?? PlayerRole.batsman;

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null ? 'New player' : 'Edit player',
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Player name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: jerseyController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Jersey number'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in PlayerRole.values)
                      ChoiceChip(
                        label: Text(r.label),
                        selected: role == r,
                        onSelected: (_) {
                          Haptics.selection();
                          setSheetState(() => role = r);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    final jersey =
                        int.tryParse(jerseyController.text.trim()) ?? 0;
                    final notifier = ref.read(playersProvider.notifier);
                    if (existing == null) {
                      await notifier.add(Player(
                        teamId: teamId,
                        name: name,
                        role: role,
                        jersey: jersey,
                      ));
                    } else {
                      await notifier.update(existing.copyWith(
                        name: name,
                        role: role,
                        jersey: jersey,
                      ));
                    }
                    Haptics.success();
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52)),
                  child: const Text('Save player'),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(playersProvider.notifier)
                          .remove(existing.id!);
                      Haptics.error();
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                    },
                    child: const Text('Delete player'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

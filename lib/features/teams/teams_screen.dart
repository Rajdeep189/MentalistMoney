import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/formatters.dart';

import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/common.dart';
import '../../models/team.dart';
import '../../providers/matches_provider.dart';
import '../../providers/teams_provider.dart';

/// Teams tab: all teams with W/L records, search and quick create.
class TeamsScreen extends ConsumerStatefulWidget {
  const TeamsScreen({super.key});

  @override
  ConsumerState<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends ConsumerState<TeamsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teams = ref.watch(teamsProvider);
    final data = ref.watch(matchesProvider);

    final filtered = teams
        .where((team) =>
            _query.isEmpty ||
            team.name.toLowerCase().contains(_query.toLowerCase()) ||
            team.shortCode.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const HomeTopBar(title: 'Teams'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search teams…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'No teams yet',
                    subtitle:
                        'Create your first two teams to start scoring matches.',
                    actionLabel: 'Add team',
                    onAction: () => _editTeam(context, null),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final team = filtered[index];
                      final record = data.recordFor(team.id ?? 0);
                      return AppCard(
                        animate: false,
                        onTap: () {
                          Haptics.light();
                          context.push('/teams/${team.id}');
                        },
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: team.teamColor,
                              child: Text(
                                team.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    team.name,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      _MiniChip(
                                          label: '${record.played} played',
                                          color: scheme.surfaceContainerHighest),
                                      _MiniChip(
                                          label: '${record.won} won',
                                          color: scheme.primaryContainer),
                                      _MiniChip(
                                          label: '${record.lost} lost',
                                          color: scheme.errorContainer),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _editTeam(context, team),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: scheme.onSurfaceVariant, size: 22),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _editTeam(BuildContext context, Team? existing) {
    showTeamEditor(context, ref, existing);
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Bottom-sheet team editor (create / rename / recolor / delete).
void showTeamEditor(BuildContext context, WidgetRef ref, Team? existing) {
  final nameController = TextEditingController(text: existing?.name ?? '');
  final shortController =
      TextEditingController(text: existing?.shortCode ?? '');
  int color = existing?.color ?? 0xFF4F6BF5;

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final scheme = Theme.of(context).colorScheme;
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
                  existing == null ? 'New team' : 'Edit team',
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Team name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: shortController,
                  decoration: const InputDecoration(
                      labelText: 'Short code (e.g. MI)'),
                  maxLength: 5,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final palette in const [
                      0xFF4F6BF5,
                      0xFF16A34A,
                      0xFFEF4444,
                      0xFFF59E0B,
                      0xFF8B5CF6,
                      0xFF14B8A6,
                      0xFFEC4899,
                    ]) ...[
                      GestureDetector(
                        onTap: () {
                          Haptics.selection();
                          setSheetState(() => color = palette);
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Color(palette),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color == palette
                                  ? scheme.onSurface
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    final short = shortController.text.trim().isEmpty
                        ? name.substring(0, 2).toUpperCase()
                        : shortController.text.trim().toUpperCase();
                    final teamsNotifier = ref.read(teamsProvider.notifier);
                    if (existing == null) {
                      await teamsNotifier.add(Team(
                        name: name,
                        shortCode: short,
                        color: color,
                      ));
                    } else {
                      await teamsNotifier.update(existing.copyWith(
                        name: name,
                        shortCode: short,
                        color: color,
                      ));
                    }
                    Haptics.success();
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  child: const Text('Save team'),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(teamsProvider.notifier)
                          .remove(existing.id!);
                      Haptics.error();
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                    },
                    child: Text(
                      'Delete team',
                      style: TextStyle(color: scheme.error),
                    ),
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

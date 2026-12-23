import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../models/team.dart';
import '../../providers/settings_provider.dart';
import '../../providers/teams_provider.dart';

/// Holds the match configuration between setup → toss → scoring.
class MatchSetup {
  final int teamAId;
  final int teamBId;
  final int overs;
  final String venue;
  final DateTime scheduledAt;

  const MatchSetup({
    this.teamAId = 0,
    this.teamBId = 0,
    this.overs = 20,
    this.venue = '',
    required this.scheduledAt,
  });

  MatchSetup copyWith({
    int? teamAId,
    int? teamBId,
    int? overs,
    String? venue,
    DateTime? scheduledAt,
  }) {
    return MatchSetup(
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      overs: overs ?? this.overs,
      venue: venue ?? this.venue,
      scheduledAt: scheduledAt ?? this.scheduledAt,
    );
  }
}

final matchSetupProvider = StateProvider<MatchSetup>(
  (ref) => MatchSetup(scheduledAt: DateTime.now()),
);

/// Match configuration: teams, overs, date/time and venue.
class MatchSetupScreen extends ConsumerStatefulWidget {
  const MatchSetupScreen({super.key});

  @override
  ConsumerState<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends ConsumerState<MatchSetupScreen> {
  final _venueController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = ref.read(settingsProvider);
      final teams = ref.read(teamsProvider);
      final current = ref.read(matchSetupProvider);
      final updated = current.copyWith(
        overs: current.overs == 20 ? settings.defaultOvers : current.overs,
        venue: current.venue.isEmpty ? settings.defaultVenue : current.venue,
        teamAId: current.teamAId == 0 && teams.isNotEmpty ? teams[0].id : current.teamAId,
        teamBId: current.teamBId == 0 && teams.length > 1 ? teams[1].id : current.teamBId,
      );
      ref.read(matchSetupProvider.notifier).state = updated;
      _venueController.text = updated.venue;
    });
  }

  @override
  void dispose() {
    _venueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teams = ref.watch(teamsProvider);
    final setup = ref.watch(matchSetupProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New match'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: teams.length < 2
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'Two teams required',
              subtitle:
                  'Create at least two teams (with players) before starting a match.',
              actionLabel: 'Go to Teams',
              onAction: () => context.go('/teams'),
            )
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Teams',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      _TeamPicker(
                        label: 'Team A',
                        teams: teams,
                        selectedId: setup.teamAId,
                        excludedId: setup.teamBId,
                        onChanged: (id) => ref
                            .read(matchSetupProvider.notifier)
                            .state = setup.copyWith(teamAId: id),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'VS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _TeamPicker(
                        label: 'Team B',
                        teams: teams,
                        selectedId: setup.teamBId,
                        excludedId: setup.teamAId,
                        onChanged: (id) => ref
                            .read(matchSetupProvider.notifier)
                            .state = setup.copyWith(teamBId: id),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Format',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final overs in [5, 10, 20, 30, 50])
                            ChoiceChip(
                              label: Text('$overs overs'),
                              selected: setup.overs == overs,
                              onSelected: (_) {
                                Haptics.selection();
                                ref.read(matchSetupProvider.notifier).state =
                                    setup.copyWith(overs: overs);
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _DateTimePill(
                              icon: Icons.calendar_month_rounded,
                              label: Fmt.date(setup.scheduledAt),
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: setup.scheduledAt,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  final current =
                                      ref.read(matchSetupProvider).scheduledAt;
                                  ref.read(matchSetupProvider.notifier).state =
                                      setup.copyWith(
                                    scheduledAt: DateTime(
                                      picked.year,
                                      picked.month,
                                      picked.day,
                                      current.hour,
                                      current.minute,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DateTimePill(
                              icon: Icons.schedule_rounded,
                              label: Fmt.time(setup.scheduledAt),
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: TimeOfDay.fromDateTime(
                                      setup.scheduledAt),
                                );
                                if (picked != null) {
                                  final current =
                                      ref.read(matchSetupProvider).scheduledAt;
                                  ref.read(matchSetupProvider.notifier).state =
                                      setup.copyWith(
                                    scheduledAt: DateTime(
                                      current.year,
                                      current.month,
                                      current.day,
                                      picked.hour,
                                      picked.minute,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _venueController,
                        decoration: const InputDecoration(
                          labelText: 'Venue (optional)',
                          prefixIcon: Icon(Icons.stadium_rounded),
                        ),
                        onChanged: (value) => ref
                            .read(matchSetupProvider.notifier)
                            .state = setup.copyWith(venue: value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: setup.teamAId == 0 ||
                          setup.teamBId == 0 ||
                          setup.teamAId == setup.teamBId
                      ? null
                      : () {
                          Haptics.medium();
                          context.go('/toss');
                        },
                  icon: const Icon(Icons.sports_volleyball_rounded),
                  label: const Text('Continue to toss'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
    );
  }
}

class _TeamPicker extends StatelessWidget {
  final String label;
  final List<Team> teams;
  final int selectedId;
  final int excludedId;
  final ValueChanged<int> onChanged;

  const _TeamPicker({
    required this.label,
    required this.teams,
    required this.selectedId,
    required this.excludedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected =
        teams.where((team) => team.id == selectedId).toList();

    return GestureDetector(
      onTap: () {
        Haptics.light();
        showModalBottomSheet(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                Text('Select $label',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                for (final team in teams.where((t) => t.id != excludedId))
                  ListTile(
                    onTap: () {
                      Haptics.selection();
                      if (team.id != null) onChanged(team.id!);
                      Navigator.of(sheetContext).pop();
                    },
                    leading: CircleAvatar(
                      backgroundColor: team.teamColor,
                      child: Text(
                        team.initials,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12),
                      ),
                    ),
                    title: Text(team.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: team.id == selectedId
                        ? Icon(Icons.check_circle_rounded,
                            color: scheme.primary)
                        : null,
                  ),
              ],
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            if (selected.isNotEmpty)
              CircleAvatar(
                radius: 18,
                backgroundColor: selected.first.teamColor,
                child: Text(
                  selected.first.initials,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12),
                ),
              )
            else
              CircleAvatar(
                radius: 18,
                backgroundColor: scheme.surfaceContainerHighest,
                child: Icon(Icons.groups_rounded,
                    size: 18, color: scheme.onSurfaceVariant),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant)),
                  Text(
                    selected.isEmpty ? 'Tap to choose' : selected.first.name,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Icon(Icons.expand_more_rounded,
                color: scheme.onSurfaceVariant, size: 22),
          ],
        ),
      ),
    );
  }
}

class _DateTimePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DateTimePill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        Haptics.light();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

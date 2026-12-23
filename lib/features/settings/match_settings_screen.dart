import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../providers/settings_provider.dart';

/// Match rules: defaults applied to every new match.
class MatchSettingsScreen extends ConsumerWidget {
  const MatchSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Match settings')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Format defaults',
                    style:
                        TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                LabeledSlider(
                  title: 'Default overs',
                  subtitle: 'Used when starting a new match',
                  value: settings.defaultOvers.toDouble(),
                  min: 2,
                  max: 50,
                  valueLabel: '${settings.defaultOvers} overs',
                  onChanged: (value) => notifier.update(settings.copyWith(
                      defaultOvers: value.round())),
                ),
                Divider(height: 18, color: scheme.outlineVariant),
                LabeledSlider(
                  title: 'Players per team',
                  subtitle: 'All out when this many wickets fall',
                  value: settings.playersPerTeam.toDouble(),
                  min: 2,
                  max: 15,
                  valueLabel: '${settings.playersPerTeam} players',
                  onChanged: (value) => notifier.update(settings.copyWith(
                      playersPerTeam: value.round())),
                ),
                Divider(height: 18, color: scheme.outlineVariant),
                LabeledSlider(
                  title: 'Max overs per bowler',
                  subtitle: 'Shown as a guideline when choosing bowlers',
                  value: settings.maxOversPerBowler.toDouble(),
                  min: 1,
                  max: 20,
                  valueLabel: '${settings.maxOversPerBowler} overs',
                  onChanged: (value) => notifier.update(settings.copyWith(
                      maxOversPerBowler: value.round())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchTile(
                  icon: Icons.waves_rounded,
                  title: 'Wides & no-balls re-bowled',
                  subtitle: 'Extras don\'t count as legal deliveries',
                  value: settings.wideReball,
                  onChanged: (value) =>
                      notifier.update(settings.copyWith(wideReball: value)),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                SwitchTile(
                  icon: Icons.sports_baseball_rounded,
                  title: 'No-ball counts as extra',
                  subtitle: 'Penalty run plus runs off the bat',
                  value: settings.noBallReball,
                  onChanged: (value) =>
                      notifier.update(settings.copyWith(noBallReball: value)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Default venue',
                    style:
                        TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: settings.defaultVenue,
                  decoration: const InputDecoration(
                    labelText: 'Venue',
                    hintText: 'e.g. Central Park Ground',
                    prefixIcon: Icon(Icons.stadium_rounded),
                  ),
                  onChanged: (value) =>
                      notifier.update(settings.copyWith(defaultVenue: value)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/db_helper.dart';
import '../../core/utils/sample_data.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/matches_provider.dart';
import '../../providers/players_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/teams_provider.dart';

/// Data & storage: sample data loader, counts, and full reset.
class DataScreen extends ConsumerStatefulWidget {
  const DataScreen({super.key});

  @override
  ConsumerState<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends ConsumerState<DataScreen> {
  bool _busy = false;

  Future<void> _loadSample() async {
    if (_busy) return;
    setState(() => _busy = true);
    await SampleData.load(ref);
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sample season loaded — explore away!')),
      );
    }
  }

  Future<void> _exitSample() async {
    if (_busy) return;
    setState(() => _busy = true);
    await SampleData.exit(ref);
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sample data removed.')),
      );
    }
  }

  Future<void> _eraseAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Erase everything?'),
        content: const Text(
          'This deletes all teams, players, matches and settings on this device. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await DbHelper.instance.wipeAll();
    await ref.read(teamsProvider.notifier).refresh();
    await ref.read(playersProvider.notifier).refresh();
    await ref.read(matchesProvider.notifier).refresh();
    await ref.read(sampleDataActiveProvider.notifier).update((_) => false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All data erased.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sampleActive = ref.watch(sampleDataActiveProvider);
    final teams = ref.watch(teamsProvider);
    final players = ref.watch(playersProvider);
    final matches = ref.watch(matchesProvider).matches;

    return Scaffold(
      appBar: AppBar(title: const Text('Sample data & storage')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Sample data',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ),
                    const NewBadge(),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  sampleActive
                      ? 'A demo season is loaded. An "Exit sample data" banner stays on top until you remove it.'
                      : 'Load easy pre-filled data (teams, players, matches) so everything is simple to understand.',
                  style:
                      TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                if (_busy)
                  const Center(
                      child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ))
                else if (sampleActive)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _exitSample,
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Exit sample data'),
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loadSample,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Load sample data'),
                      style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('On this device',
                    style:
                        TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _CountRow(label: 'Teams', value: '${teams.length}'),
                _CountRow(label: 'Players', value: '${players.length}'),
                _CountRow(label: 'Matches', value: '${matches.length}'),
                _CountRow(
                  label: 'Storage',
                  value: '100% local',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Everything runs offline — no account, no cloud, no tracking.',
                  style:
                      TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _eraseAll,
                    icon: const Icon(Icons.delete_forever_rounded),
                    label: const Text('Erase all data'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  final String label;
  final String value;

  const _CountRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant)),
          const Spacer(),
          Text(value,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

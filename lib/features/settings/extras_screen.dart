import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';
import '../../providers/extras_provider.dart';
import '../../providers/matches_provider.dart';
import '../../providers/teams_provider.dart';

/// Extras — a locked "Pro" tools page. The premium panel is only visible
/// after a long-press on the lock icon followed by a secret code. Nothing
/// here ever leaks into the match toss flow.
class ExtrasScreen extends ConsumerStatefulWidget {
  const ExtrasScreen({super.key});

  @override
  ConsumerState<ExtrasScreen> createState() => _ExtrasScreenState();
}

class _ExtrasScreenState extends ConsumerState<ExtrasScreen> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cheat = ref.watch(tossCheatProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Extras')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (!cheat.unlocked) _LockedCard(onUnlock: () => setState(() {})),
          if (cheat.unlocked) ...[
            _ProPanel(cheat: cheat),
            const SizedBox(height: 14),
            _SlotEditor(cheat: cheat),
          ],
        ],
      ),
    );
  }
}

/// The lock card shown before unlock. Long-press the lock to open the
/// code dialog — no hint is given anywhere else in the app.
class _LockedCard extends StatelessWidget {
  final VoidCallback onUnlock;

  const _LockedCard({required this.onUnlock});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, Colors.black, 0.35)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.4),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.workspace_premium_rounded,
                color: Colors.white, size: 36),
          ),
          const SizedBox(height: 18),
          const Text(
            'Pro Tools',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'This area contains premium features.\nUpgrade to unlock professional-grade tools.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 22),
          GestureDetector(
            onLongPressStart: (_) => Haptics.heavy(),
            onLongPress: () => _askCode(context),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_rounded, size: 19, color: scheme.primary),
                  const SizedBox(width: 9),
                  Text(
                    'Pro features locked',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Licensed users: long-press the lock.',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  void _askCode(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => Consumer(
        builder: (context, ref, _) => AlertDialog(
          title: const Text('Enter license code'),
          content: TextField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Code'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ok = await ref
                    .read(tossCheatProvider.notifier)
                    .tryUnlock(controller.text.trim());
                if (ok) {
                  Haptics.success();
                  Navigator.of(dialogContext).pop();
                  onUnlock();
                } else {
                  Haptics.error();
                  controller.clear();
                }
              },
              child: const Text('Unlock'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProPanel extends StatelessWidget {
  final TossCheat cheat;

  const _ProPanel({required this.cheat});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Consumer(
      builder: (context, ref, _) {
        final notifier = ref.read(tossCheatProvider.notifier);
        final data = ref.watch(matchesProvider);
        final upcoming = data.matches
            .where((match) => match.status.name == 'scheduled')
            .length;
        final used = cheat.cursor;
        final capacity = cheat.repeats * TossCheatNotifier.slotCount;

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_rounded,
                      color: Color(0xFF16A34A), size: 22),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Pro tools active',
                        style: TextStyle(
                            fontSize: 15.5, fontWeight: FontWeight.w800)),
                  ),
                  const NewBadge(),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Master switch controls the premium automation.',
                style:
                    TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              SwitchTile(
                icon: Icons.power_settings_new_rounded,
                title: 'Master switch',
                subtitle: cheat.enabled
                    ? 'Automation is running'
                    : 'Automation is paused',
                value: cheat.enabled,
                onChanged: (value) {
                  Haptics.medium();
                  notifier.setEnabled(value);
                },
              ),
              Divider(height: 16, color: scheme.outlineVariant),
              LabeledSlider(
                title: 'Repeat count',
                subtitle:
                    'How many upcoming matches the slots apply to (1–10)',
                value: cheat.repeats.toDouble(),
                min: 1,
                max: 10,
                valueLabel: '${cheat.repeats}×',
                onChanged: (value) => notifier.setRepeats(value.round()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _StatusChip(
                      label: '$upcoming upcoming', color: scheme.primary),
                  const SizedBox(width: 8),
                  _StatusChip(
                      label: '$used / $capacity used',
                      color: const Color(0xFFF59E0B)),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    Haptics.medium();
                    notifier.resetCursor();
                  },
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Reset usage counter'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SlotEditor extends StatelessWidget {
  final TossCheat cheat;

  const _SlotEditor({required this.cheat});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Consumer(
      builder: (context, ref, _) {
        final teams = ref.watch(teamsProvider);
        final nameA =
            teams.isNotEmpty ? teams.first.name : 'Team A';
        final nameB =
            teams.length > 1 ? teams[1].name : 'Team B';

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Configured slots',
                  style:
                      TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'Each slot drives one upcoming match. Slots fill in order.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < TossCheatNotifier.slotCount; i++)
                _SlotRow(
                  index: i,
                  slot: cheat.slots[i],
                  nameA: nameA,
                  nameB: nameB,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SlotRow extends StatelessWidget {
  final int index;
  final TossCheatSlot slot;
  final String nameA;
  final String nameB;

  const _SlotRow({
    required this.index,
    required this.slot,
    required this.nameA,
    required this.nameB,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Consumer(
      builder: (context, ref, _) {
        final notifier = ref.read(tossCheatProvider.notifier);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Slot ${index + 1}',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _Segment(
                label: 'Winner',
                options: [nameA, nameB],
                selected: slot.winner == 'teamA' ? 0 : 1,
                onSelected: (choice) {
                  Haptics.selection();
                  notifier.setSlot(
                      index, slot.copyWith(winner: choice == 0 ? 'teamA' : 'teamB'));
                },
              ),
              const SizedBox(height: 8),
              _Segment(
                label: 'Coin face',
                constOptions: ['Heads', 'Tails'],
                selected: slot.face == 'heads' ? 0 : 1,
                onSelected: (choice) {
                  Haptics.selection();
                  notifier.setSlot(
                      index, slot.copyWith(face: choice == 0 ? 'heads' : 'tails'));
                },
              ),
              const SizedBox(height: 8),
              _Segment(
                label: 'Decision',
                constOptions: ['Bat', 'Bowl'],
                selected: slot.decision == 'bat' ? 0 : 1,
                onSelected: (choice) {
                  Haptics.selection();
                  notifier.setSlot(index,
                      slot.copyWith(decision: choice == 0 ? 'bat' : 'bowl'));
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final List<String>? options;
  final List<String>? constOptions;
  final int selected;
  final ValueChanged<int> onSelected;

  const _Segment({
    required this.label,
    this.options,
    this.constOptions,
    required this.selected,
    required this.onSelected,
  }) : assert(options != null || constOptions != null);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = options ?? constOptions!;
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant),
          ),
        ),
        for (var i = 0; i < items.length; i++)
          GestureDetector(
            onTap: () => onSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: selected == i
                    ? scheme.primary
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                items[i],
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected == i
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}

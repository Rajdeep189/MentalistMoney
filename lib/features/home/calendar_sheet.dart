import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';

/// Selected day filter for the home dashboard (null = no date / overview).
final homeDateProvider = StateProvider<DateTime?>((ref) => null);

/// A popup slide card calendar. Picks one day; "Clear" removes the filter.
Future<void> showCalendarSheet(BuildContext context) async {
  final scheme = Theme.of(context).colorScheme;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final selected = ref.watch(homeDateProvider);
        DateTime displayed = selected ?? DateTime.now();

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final firstDay = DateTime(displayed.year, displayed.month, 1);
            final daysInMonth =
                DateTime(displayed.year, displayed.month + 1, 0).day;
            final leadingBlanks = firstDay.weekday % 7; // Sun = 0

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          Fmt.monthYear(displayed),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _RoundBtn(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => setSheetState(() {
                          displayed = DateTime(
                              displayed.year, displayed.month - 1, 1);
                        }),
                      ),
                      const SizedBox(width: 8),
                      _RoundBtn(
                        icon: Icons.chevron_right_rounded,
                        onTap: () => setSheetState(() {
                          displayed = DateTime(
                              displayed.year, displayed.month + 1, 1);
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final label in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                        Expanded(
                          child: Center(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leadingBlanks + daysInMonth,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                    ),
                    itemBuilder: (context, index) {
                      if (index < leadingBlanks) {
                        return const SizedBox.shrink();
                      }
                      final day = index - leadingBlanks + 1;
                      final date = DateTime(
                          displayed.year, displayed.month, day);
                      final isSelected = selected != null &&
                          selected.year == date.year &&
                          selected.month == date.month &&
                          selected.day == date.day;
                      final isToday = DateTime.now().year == date.year &&
                          DateTime.now().month == date.month &&
                          DateTime.now().day == date.day;

                      return GestureDetector(
                        onTap: () {
                          Haptics.light();
                          ref.read(homeDateProvider.notifier).state = date;
                          Navigator.of(sheetContext).pop();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? scheme.primary
                                : isToday
                                    ? scheme.primaryContainer
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? scheme.onPrimary
                                    : isToday
                                        ? scheme.onPrimaryContainer
                                        : scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Haptics.selection();
                            ref.read(homeDateProvider.notifier).state = null;
                            Navigator.of(sheetContext).pop();
                          },
                          child: const Text('Clear date'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Haptics.light();
                            ref.read(homeDateProvider.notifier).state =
                                DateTime.now();
                            Navigator.of(sheetContext).pop();
                          },
                          child: const Text('Today'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 19, color: scheme.onSurface),
      ),
    );
  }
}

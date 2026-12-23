import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/formatters.dart';

import '../../core/theme/appearance.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';

/// Navigation bar styling — bar style, alignment, labels, indicators,
/// opacity, blur and height, exactly like the reference design.
class NavigationSettingsScreen extends ConsumerWidget {
  const NavigationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Navigation bar')),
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
                      child: Text('Customize navigation bar',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ),
                    const NewBadge(),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Custom styles and button placements active',
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PickerTile<BarStyle>(
            icon: Icons.view_day_outlined,
            title: 'Bar style',
            value: appearance.barStyle,
            labelOf: (value) => switch (value) {
              BarStyle.glass => 'Liquid glass',
              BarStyle.floating => 'Floating',
              BarStyle.solid => 'Solid',
            },
            onChanged: (value) {
              Haptics.selection();
              notifier.setBarStyle(value);
            },
          ),
          _PickerTile<NavAlign>(
            icon: Icons.align_horizontal_center_rounded,
            title: 'Horizontal alignment',
            value: appearance.navAlign,
            labelOf: (value) => value == NavAlign.center ? 'Center' : 'Start',
            onChanged: (value) {
              Haptics.selection();
              notifier.setNavAlign(value);
            },
          ),
          _PickerTile<ActionPos>(
            icon: Icons.add_circle_outline_rounded,
            title: 'Action button position',
            value: appearance.actionPos,
            labelOf: (value) => switch (value) {
              ActionPos.defaultFab => 'Default FAB',
              ActionPos.centerTab => 'Center tab',
              ActionPos.hidden => 'Hidden',
            },
            onChanged: (value) {
              Haptics.selection();
              notifier.setActionPos(value);
            },
          ),
          _PickerTile<TabContent>(
            icon: Icons.space_dashboard_outlined,
            title: 'Tab item content',
            value: appearance.tabContent,
            labelOf: (value) => switch (value) {
              TabContent.iconLabel => 'Icon and label',
              TabContent.icon => 'Icon only',
              TabContent.label => 'Label only',
            },
            onChanged: (value) {
              Haptics.selection();
              notifier.setTabContent(value);
            },
          ),
          _PickerTile<LabelMode>(
            icon: Icons.sell_outlined,
            title: 'Tab labels',
            value: appearance.labelMode,
            labelOf: (value) =>
                value == LabelMode.always ? 'Always show' : 'Selected only',
            onChanged: (value) {
              Haptics.selection();
              notifier.setLabelMode(value);
            },
          ),
          _PickerTile<LabelPos>(
            icon: Icons.format_align_left_rounded,
            title: 'Label position',
            value: appearance.labelPos,
            labelOf: (value) => value == LabelPos.right ? 'Right' : 'Bottom',
            onChanged: (value) {
              Haptics.selection();
              notifier.setLabelPos(value);
            },
          ),
          _PickerTile<IndicatorShape>(
            icon: Icons.circle_outlined,
            title: 'Tab indicator shape',
            value: appearance.indicatorShape,
            labelOf: (value) => switch (value) {
              IndicatorShape.pill => 'Pill',
              IndicatorShape.underline => 'Underline',
              IndicatorShape.none => 'None',
            },
            onChanged: (value) {
              Haptics.selection();
              notifier.setIndicatorShape(value);
            },
          ),
          _PickerTile<SelectedTabStyle>(
            icon: Icons.colorize_outlined,
            title: 'Selected tab',
            value: appearance.selectedTab,
            labelOf: (value) => switch (value) {
              SelectedTabStyle.translucent => 'Translucent',
              SelectedTabStyle.tonal => 'Tonal',
              SelectedTabStyle.solid => 'Solid',
            },
            onChanged: (value) {
              Haptics.selection();
              notifier.setSelectedTab(value);
            },
          ),
          _PickerTile<BarBg>(
            icon: Icons.blur_on_rounded,
            title: 'Bar background',
            value: appearance.barBg,
            labelOf: (value) => switch (value) {
              BarBg.blur => 'Blur',
              BarBg.solid => 'Solid',
              BarBg.none => 'Transparent',
            },
            onChanged: (value) {
              Haptics.selection();
              notifier.setBarBg(value);
            },
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: [
                LabeledSlider(
                  title: 'Bar opacity',
                  subtitle: 'Lower lets more of the page show through',
                  value: appearance.barOpacity,
                  min: 0,
                  max: 100,
                  valueLabel: '${appearance.barOpacity.round()}%',
                  onChanged: (value) => notifier.setBarOpacity(value),
                ),
                Divider(height: 18, color: scheme.outlineVariant),
                LabeledSlider(
                  title: 'Blur Strength',
                  subtitle: 'Adjust blur intensity across blur-enabled widgets',
                  value: appearance.navBlurSigma,
                  min: 1,
                  max: 20,
                  valueLabel: '${appearance.navBlurSigma.round()} sigma',
                  onChanged: (value) => notifier.setNavBlurSigma(value),
                ),
                Divider(height: 18, color: scheme.outlineVariant),
                LabeledSlider(
                  title: 'Bar height',
                  subtitle: 'Make the bar taller or shorter',
                  value: appearance.barHeight,
                  min: 52,
                  max: 84,
                  valueLabel: '${appearance.barHeight.round()} dp',
                  onChanged: (value) => notifier.setBarHeight(value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Settings row that cycles through enum values on tap.
class _PickerTile<T> extends StatelessWidget {
  final IconData icon;
  final String title;
  final T value;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  const _PickerTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        animate: false,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: () {
          final options = _options;
          final index = options.indexOf(value);
          onChanged(options[(index + 1) % options.length]);
        },
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 20, color: scheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w600)),
                  Text(
                    labelOf(value),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.swap_horiz_rounded,
                color: scheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}

extension _PickerTileOptions<T> on _PickerTile<T> {
  List<T> get _options {
    // Type-based lookup keeps the tile generic without codegen.
    if (T == BarStyle) return BarStyle.values as List<T>;
    if (T == NavAlign) return NavAlign.values as List<T>;
    if (T == ActionPos) return ActionPos.values as List<T>;
    if (T == TabContent) return TabContent.values as List<T>;
    if (T == LabelMode) return LabelMode.values as List<T>;
    if (T == LabelPos) return LabelPos.values as List<T>;
    if (T == IndicatorShape) return IndicatorShape.values as List<T>;
    if (T == SelectedTabStyle) return SelectedTabStyle.values as List<T>;
    if (T == BarBg) return BarBg.values as List<T>;
    return [value];
  }
}

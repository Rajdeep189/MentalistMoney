import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/formatters.dart';

import '../../core/theme/appearance.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/common.dart';

/// Appearance studio: theme mode, AMOLED black, dynamic color styles,
/// corners, blur, card style & animations — everything syncs live.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Theme & colors')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          SegmentedOptions<ThemeModePref>(
            options: const [
              (value: ThemeModePref.system, label: 'System', icon: Icons.brightness_auto_rounded),
              (value: ThemeModePref.light, label: 'Light', icon: Icons.light_mode_rounded),
              (value: ThemeModePref.dark, label: 'Dark', icon: Icons.dark_mode_rounded),
            ],
            selected: appearance.themeMode,
            onSelected: (value) {
              Haptics.selection();
              notifier.setThemeMode(value);
            },
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchTile(
                  icon: Icons.contrast_rounded,
                  title: 'Just black',
                  subtitle: 'Pure AMOLED black in dark mode',
                  value: appearance.justBlack,
                  onChanged: (value) {
                    Haptics.light();
                    notifier.setJustBlack(value);
                  },
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                SwitchTile(
                  icon: Icons.color_lens_outlined,
                  title: 'Dynamic Color',
                  subtitle: 'Change the theme color based on the style below',
                  value: appearance.dynamicColor,
                  onChanged: (value) {
                    Haptics.light();
                    notifier.setDynamicColor(value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Color style',
                    style:
                        TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.82,
                  children: [
                    for (final style in ColorStyles.all)
                      _ColorSwatch(
                        style: style,
                        selected: appearance.colorStyleId == style.id,
                        enabled: appearance.dynamicColor,
                        onTap: () {
                          Haptics.selection();
                          notifier.setColorStyle(style.id);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Corners',
                    style:
                        TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius:
                            BorderRadius.circular(appearance.cornerRadius),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      appearance.cornerRadius >= 28
                          ? 'Extra round'
                          : appearance.cornerRadius >= 18
                              ? 'Rounded'
                              : appearance.cornerRadius >= 10
                                  ? 'Soft'
                                  : 'Sharp',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LabeledSlider(
                  title: 'Corner radius',
                  value: appearance.cornerRadius,
                  min: 4,
                  max: 32,
                  valueLabel: '${appearance.cornerRadius.round()} px',
                  onChanged: (value) => notifier.setCornerRadius(value),
                ),
                Divider(height: 20, color: scheme.outlineVariant),
                SwitchTile(
                  icon: Icons.radio_button_unchecked_rounded,
                  title: 'Round action button',
                  subtitle: 'Keep the add button a circle with any corners',
                  value: appearance.roundActionButton,
                  onChanged: (value) {
                    Haptics.light();
                    notifier.setRoundActionButton(value);
                  },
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
                  icon: Icons.blur_on_rounded,
                  title: 'Blur Effect',
                  subtitle: 'Blur effect on the app',
                  value: appearance.blurEnabled,
                  onChanged: (value) {
                    Haptics.light();
                    notifier.setBlurEnabled(value);
                  },
                ),
                if (appearance.blurEnabled) ...[
                  Divider(height: 1, color: scheme.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: LabeledSlider(
                      title: 'Blur Strength',
                      subtitle: 'Adjust blur intensity across blur-enabled widgets',
                      value: appearance.blurSigma,
                      min: 1,
                      max: 20,
                      valueLabel: '${appearance.blurSigma.round()} sigma',
                      onChanged: (value) => notifier.setBlurSigma(value),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Card style',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ),
                    const NewBadge(),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Colors follow your theme automatically.',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final style in CardStyle.values)
                      ChoiceChip(
                        label: Text(switch (style) {
                          CardStyle.tonal => 'Tonal',
                          CardStyle.elevated => 'Elevated',
                          CardStyle.glass => 'Blur glass',
                          CardStyle.outlined => 'Outlined',
                        }),
                        selected: appearance.cardStyle == style,
                        onSelected: (_) {
                          Haptics.selection();
                          notifier.setCardStyle(style);
                        },
                      ),
                  ],
                ),
                Divider(height: 20, color: scheme.outlineVariant),
                SwitchTile(
                  icon: Icons.animation_rounded,
                  title: 'Card animations',
                  subtitle: 'Beautiful entrance animations on cards',
                  value: appearance.cardAnimations,
                  onChanged: (value) {
                    Haptics.light();
                    notifier.setCardAnimations(value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () {
              Haptics.medium();
              notifier.resetAppearance();
            },
            child: const Text('Reset appearance'),
          ),
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final ColorStyle style;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _ColorSwatch({
    required this.style,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    style.seed,
                    Color.lerp(style.seed, Colors.black, 0.45)!,
                  ],
                ),
                border: Border.all(
                  color: selected ? scheme.onSurface : Colors.transparent,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: style.seed.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: style.alt1,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.6),
                            width: 1.5),
                      ),
                    ),
                  ),
                  if (selected)
                    Center(
                      child: Icon(Icons.check_rounded,
                          color: Colors.white.withValues(alpha: 0.95),
                          size: 22),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(
              style.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

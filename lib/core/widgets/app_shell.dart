import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/whats_new_sheet.dart';
import '../../providers/updates_provider.dart';
import '../theme/appearance.dart';
import '../utils/formatters.dart';
import '../utils/sample_data.dart';
import '../../providers/settings_provider.dart';

/// Tab identity for the custom navigation bar.
class ShellTab {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String location;

  const ShellTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.location,
  });
}

const shellTabs = <ShellTab>[
  ShellTab(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    location: '/home',
  ),
  ShellTab(
    label: 'Matches',
    icon: Icons.sports_cricket_outlined,
    activeIcon: Icons.sports_cricket_rounded,
    location: '/matches',
  ),
  ShellTab(
    label: 'Teams',
    icon: Icons.groups_outlined,
    activeIcon: Icons.groups_rounded,
    location: '/teams',
  ),
  ShellTab(
    label: 'Stats',
    icon: Icons.query_stats_outlined,
    activeIcon: Icons.query_stats_rounded,
    location: '/stats',
  ),
  ShellTab(
    label: 'Settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
    location: '/settings',
  ),
];

/// The app shell: branch navigation + the fully styleable nav bar and
/// the round action button ("New match").
class AppShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final sampleActive = ref.watch(sampleDataActiveProvider);
    final index = navigationShell.currentIndex;

    return Scaffold(
      extendBody: true,
      body: Column(
        children: [
          if (sampleActive) const _SampleBanner(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              child: KeyedSubtree(
                key: ValueKey(index),
                child: navigationShell,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: appearance.actionPos == ActionPos.defaultFab
          ? _NewMatchFab(appearance: appearance)
          : null,
      bottomNavigationBar: _NavBar(
        appearance: appearance,
        currentIndex: index,
        onTap: (i) {
          Haptics.selection();
          navigationShell.goBranch(i);
        },
        onAction: () {
          Haptics.medium();
          context.go('/new-match');
        },
      ),
    );
  }
}

class _NewMatchFab extends StatelessWidget {
  final AppearanceState appearance;

  const _NewMatchFab({required this.appearance});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FloatingActionButton(
      onPressed: () {
        Haptics.medium();
        context.go('/new-match');
      },
      shape: appearance.roundActionButton
          ? const CircleBorder()
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(appearance.cornerRadius),
            ),
      child: const Icon(Icons.add_rounded, size: 28),
    );
  }
}

/// The Paisa-style floating navigation pill with every style knob applied.
class _NavBar extends StatelessWidget {
  final AppearanceState appearance;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAction;

  const _NavBar({
    required this.appearance,
    required this.currentIndex,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasCenterAction = appearance.actionPos == ActionPos.centerTab;
    // Five tabs always; a center action inserts an extra slot in the middle.
    final tabs = List<ShellTab>.from(shellTabs);

    final bgColor = appearance.barBg == BarBg.none
        ? Colors.transparent
        : scheme.surfaceContainerHighest
            .withValues(alpha: appearance.barOpacity / 100);

    final radius = BorderRadius.circular(999);
    final height = appearance.barHeight;

    Widget barContent = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 8,
        vertical: hasCenterAction ? 8 : 6,
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (hasCenterAction && i == 2)
              _CenterAction(
                appearance: appearance,
                onTap: onAction,
              ),
            Expanded(
              child: _NavTabItem(
                tab: tabs[i],
                selected: currentIndex == i,
                appearance: appearance,
                onTap: () => onTap(i),
              ),
            ),
          ],
        ],
      ),
    );

    final positionedBar = Padding(
      padding: EdgeInsets.only(
        left: appearance.navAlign == NavAlign.center ? 24 : 12,
        right: appearance.navAlign == NavAlign.center ? 24 : 12,
        bottom: 10,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: appearance.barBg == BarBg.blur && appearance.blurEnabled
            ? BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: appearance.navBlurSigma,
                  sigmaY: appearance.navBlurSigma,
                ),
                child: _barContainer(barContent, bgColor, height, scheme),
              )
            : _barContainer(barContent, bgColor, height, scheme),
      ),
    );

    return SafeArea(top: false, child: positionedBar);
  }

  Widget _barContainer(
    Widget child,
    Color color,
    double height,
    ColorScheme scheme,
  ) {
    final showSurface = appearance.barBg != BarBg.none;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: showSurface
            ? color
            : scheme.surfaceContainerHighest.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: appearance.barStyle == BarStyle.floating
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

class _CenterAction extends StatelessWidget {
  final AppearanceState appearance;
  final VoidCallback onTap;

  const _CenterAction({required this.appearance, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: scheme.primary,
          shape: appearance.roundActionButton
              ? BoxShape.circle
              : BoxShape.rectangle,
          borderRadius: appearance.roundActionButton
              ? null
              : BorderRadius.circular(appearance.cornerRadius),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.4),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(Icons.add_rounded, color: scheme.onPrimary, size: 26),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  final ShellTab tab;
  final bool selected;
  final AppearanceState appearance;
  final VoidCallback onTap;

  const _NavTabItem({
    required this.tab,
    required this.selected,
    required this.appearance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final Color contentColor;
    switch (appearance.selectedTab) {
      case SelectedTabStyle.solid:
        contentColor = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
      default:
        contentColor = selected ? scheme.primary : scheme.onSurfaceVariant;
    }

    final showLabel = appearance.tabContent != TabContent.icon &&
        (appearance.labelMode == LabelMode.always || selected);
    final showIcon = appearance.tabContent != TabContent.label;

    final icon = Icon(
      selected ? tab.activeIcon : tab.icon,
      size: 22,
      color: contentColor,
    );
    final label = Text(
      tab.label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: contentColor,
      ),
    );

    final bool inline = appearance.labelPos == LabelPos.right && showLabel;

    final inner = inline
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showIcon) icon,
              if (showIcon && showLabel) const SizedBox(width: 6),
              if (showLabel) label,
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showIcon) icon,
              if (showIcon && showLabel) const SizedBox(height: 3),
              if (showLabel) label,
            ],
          );

    Widget highlight = inner;
    if (selected) {
      highlight = AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: inline ? 12 : 10,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: switch (appearance.selectedTab) {
            SelectedTabStyle.translucent =>
              scheme.onSurface.withValues(alpha: 0.10),
            SelectedTabStyle.tonal => scheme.primaryContainer,
            SelectedTabStyle.solid => scheme.primary,
          },
          borderRadius: appearance.indicatorShape == IndicatorShape.pill
              ? BorderRadius.circular(999)
              : BorderRadius.circular(12),
        ),
        child: inner,
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          highlight,
          if (selected && appearance.indicatorShape == IndicatorShape.underline)
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 18,
              height: 3,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shared app bar with the "What's new" catalog button on the right.
class HomeTopBar extends ConsumerWidget {
  final String title;

  const HomeTopBar({super.key, required this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasNew = ref.watch(updatesHasNewProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          _RoundAction(
            icon: Icons.receipt_long_rounded,
            badge: hasNew,
            onTap: () {
              Haptics.light();
              showWhatsNewSheet(context, ref);
            },
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final bool badge;
  final VoidCallback onTap;

  const _RoundAction({
    required this.icon,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          shape: BoxShape.circle,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(child: Icon(icon, size: 21, color: scheme.onSurface)),
            if (badge)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Top banner shown while sample data is loaded ("Exit sample data").
class _SampleBanner extends ConsumerWidget {
  const _SampleBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFF59E0B),
              const Color(0xFFF59E0B).withValues(alpha: 0.85),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.science_rounded, color: Colors.white, size: 19),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Sample data active',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                Haptics.medium();
                SampleData.exit(ref);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Exit sample data',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

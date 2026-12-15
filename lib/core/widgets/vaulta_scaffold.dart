import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_themes.dart';
import '../theme/mesh_background.dart';
import '../theme/theme_controller.dart';
import '../utils/haptics.dart';

/// The app shell: mesh canvas + floating glass bottom navigation with a
/// raised center Transfer action (blending both reference designs).
class VaultaScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const VaultaScaffold({super.key, required this.navigationShell});

  static const List<_NavItem> _items = [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.credit_card_rounded, label: 'Cards'),
    _NavItem(icon: Icons.swap_horiz_rounded, label: 'Transfer'),
    _NavItem(icon: Icons.insights_rounded, label: 'Insights'),
    _NavItem(icon: Icons.grid_view_rounded, label: 'More'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final index = navigationShell.currentIndex;

    return Scaffold(
      body: Stack(
        children: [
          MeshBackground(theme: theme),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey(index),
              child: navigationShell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        theme: theme,
        currentIndex: index,
        onTap: (i) {
          Haptics.selection();
          navigationShell.goBranch(i);
        },
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}

class _BottomNav extends StatelessWidget {
  final VaultaTheme theme;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({
    required this.theme,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<_NavItem> _items = VaultaScaffold._items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: theme.isDark
                    ? theme.card.withValues(alpha: 0.72)
                    : Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: theme.border),
                boxShadow: [
                  BoxShadow(
                    color: theme.shadow,
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(child: _NavButton(
                      item: _items[i],
                      theme: theme,
                      selected: i == currentIndex,
                      isCenter: i == 2,
                      onTap: () => onTap(i),
                    )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final VaultaTheme theme;
  final bool selected;
  final bool isCenter;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.theme,
    required this.selected,
    required this.isCenter,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isCenter) {
      return Center(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [theme.accent, theme.accentSoft],
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.accent.withValues(alpha: 0.45),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(item.icon, color: theme.onAccent, size: 26),
          ),
        ),
      );
    }

    final color = selected ? theme.accent : theme.inkFaint;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(item.icon, size: 23, color: color),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: selected ? 14 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: theme.accent,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

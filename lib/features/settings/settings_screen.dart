import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/common.dart';
import '../../providers/updates_provider.dart';

/// Settings hub — every feature lives in its own subcategory.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final hasNew = ref.watch(updatesHasNewProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 130),
        children: [
          const HomeTopBar(title: 'Settings'),
          const SizedBox(height: 8),
          _Section('Match'),
          AppCard(
            animate: false,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingTile(
                  icon: Icons.tune_rounded,
                  title: 'Match settings',
                  subtitle: 'Default overs, squad size, rules',
                  onTap: () => context.push('/settings/match'),
                ),
              ],
            ),
          ),
          _Section('Appearance'),
          AppCard(
            animate: false,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingTile(
                  icon: Icons.palette_outlined,
                  title: 'Theme & colors',
                  subtitle: 'Color styles, corners, blur, cards',
                  showBadge: true,
                  onTap: () => context.push('/settings/appearance'),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                SettingTile(
                  icon: Icons.space_dashboard_outlined,
                  title: 'Navigation bar',
                  subtitle: 'Bar style, position, height, opacity',
                  showBadge: true,
                  onTap: () => context.push('/settings/navigation'),
                ),
              ],
            ),
          ),
          _Section('Data'),
          AppCard(
            animate: false,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingTile(
                  icon: Icons.download_for_offline_outlined,
                  title: 'Sample data & storage',
                  subtitle: 'Load demo season, export, erase',
                  showBadge: true,
                  onTap: () => context.push('/settings/data'),
                ),
              ],
            ),
          ),
          _Section('Extras'),
          AppCard(
            animate: false,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingTile(
                  icon: Icons.workspace_premium_rounded,
                  title: 'Extras (Pro)',
                  subtitle: 'Premium tools — unlock required',
                  showBadge: true,
                  trailing: Icon(Icons.lock_rounded,
                      size: 18, color: scheme.onSurfaceVariant),
                  onTap: () => context.push('/settings/extras'),
                ),
              ],
            ),
          ),
          _Section('About'),
          AppCard(
            animate: false,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingTile(
                  icon: Icons.receipt_long_rounded,
                  title: "What's new",
                  subtitle: 'Updates, fixes & changelog',
                  trailing: hasNew ? const NewBadge() : null,
                  onTap: () => context.push('/settings/about'),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                const SettingTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Version',
                  subtitle: 'Cricket Scorer Pro 1.1.0 · offline & private',
                  trailing: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Made for scorers · ${Fmt.date(DateTime.now())}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;

  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: scheme.primary,
        ),
      ),
    );
  }
}

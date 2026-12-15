import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_themes.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';

/// More tab / Settings: identity, theme studio, currency, security,
/// feature shortcuts, and the demo reset.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final settings = ref.watch(settingsProvider);
    final themeState = ref.watch(themeControllerProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Text(
            'Settings',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: theme.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 18),

          // ── Profile ────────────────────────────────────────────────────
          GlassCard(
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Profile', style: _sectionStyle(theme)),
                const SizedBox(height: 14),
                _SettingTile(
                  theme: theme,
                  icon: Icons.person_rounded,
                  label: 'Your name',
                  value: settings.userName.isEmpty ? 'Not set' : settings.userName,
                  onTap: () => _editName(context, settings.userName),
                ),
                Divider(color: theme.border),
                _SettingTile(
                  theme: theme,
                  icon: Icons.branding_watermark_rounded,
                  label: 'App name',
                  value: settings.appName,
                  onTap: () => _editAppName(context, settings.appName),
                ),
                Divider(color: theme.border),
                _SettingTile(
                  theme: theme,
                  icon: Icons.currency_exchange_rounded,
                  label: 'Currency',
                  value: '${CurrencyFormatter.symbolFor(settings.currencyCode)} ${settings.currencyCode}',
                  onTap: () => _editCurrency(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Theme studio ───────────────────────────────────────────────
          GlassCard(
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme studio', style: _sectionStyle(theme)),
                const SizedBox(height: 6),
                Text(
                  'Live-switchable — the whole app re-themes instantly.',
                  style: TextStyle(fontSize: 12, color: theme.inkMuted),
                ),
                const SizedBox(height: 14),
                for (final mode in VaultaThemeMode.values)
                  _ThemeOption(
                    theme: theme,
                    mode: mode,
                    selected: themeState.mode == mode,
                    onTap: () {
                      Haptics.selection();
                      ref.read(themeControllerProvider.notifier).setMode(mode);
                    },
                  ),
                const SizedBox(height: 12),
                Text('Accent color', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final accent in AccentPresets.all) ...[
                      GestureDetector(
                        onTap: () {
                          Haptics.selection();
                          ref.read(themeControllerProvider.notifier).setAccent(accent.id);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: themeState.accentId == accent.id
                                  ? theme.ink
                                  : theme.border,
                              width: themeState.accentId == accent.id ? 3 : 1.5,
                            ),
                          ),
                          child: themeState.accentId == accent.id
                              ? Icon(Icons.check_rounded, color: theme.onAccent, size: 20)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Security ──────────────────────────────────────────────────
          GlassCard(
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Security', style: _sectionStyle(theme)),
                const SizedBox(height: 14),
                SwitchListTile(
                  value: settings.lockEnabled,
                  onChanged: (value) {
                    Haptics.light();
                    if (value && !settings.pinSet) {
                      _editPin(context);
                    } else {
                      ref.read(settingsProvider.notifier).setLockEnabled(value);
                    }
                  },
                  title: Text('App lock (PIN)', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: theme.ink)),
                  contentPadding: EdgeInsets.zero,
                ),
                Divider(color: theme.border),
                SwitchListTile(
                  value: settings.biometricEnabled,
                  onChanged: (value) {
                    Haptics.light();
                    ref.read(settingsProvider.notifier).setBiometricEnabled(value);
                  },
                  title: Text('Biometric unlock', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: theme.ink)),
                  contentPadding: EdgeInsets.zero,
                ),
                Divider(color: theme.border),
                SwitchListTile(
                  value: settings.notificationsEnabled,
                  onChanged: (value) {
                    Haptics.light();
                    ref.read(settingsProvider.notifier).setNotificationsEnabled(value);
                  },
                  title: Text('Payment notifications', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: theme.ink)),
                  contentPadding: EdgeInsets.zero,
                ),
                if (settings.pinSet) ...[
                  Divider(color: theme.border),
                  _SettingTile(
                    theme: theme,
                    icon: Icons.pin_rounded,
                    label: 'Change PIN',
                    value: '••••',
                    onTap: () => _editPin(context),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Features ──────────────────────────────────────────────────
          GlassCard(
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Vaulta tools', style: _sectionStyle(theme)),
                const SizedBox(height: 14),
                _SettingTile(
                  theme: theme,
                  icon: Icons.account_balance_rounded,
                  label: 'Debts & installments',
                  value: 'Manage',
                  onTap: () => context.push('/more/debts'),
                ),
                Divider(color: theme.border),
                _SettingTile(
                  theme: theme,
                  icon: Icons.receipt_long_rounded,
                  label: 'Invoices',
                  value: 'Create & track',
                  onTap: () => context.push('/more/invoices'),
                ),
                Divider(color: theme.border),
                _SettingTile(
                  theme: theme,
                  icon: Icons.savings_rounded,
                  label: 'Deposits (FD / RD)',
                  value: 'Plans',
                  onTap: () => context.push('/more/deposits'),
                ),
                Divider(color: theme.border),
                _SettingTile(
                  theme: theme,
                  icon: Icons.science_rounded,
                  label: 'Sandbox & demo tools',
                  value: 'Generate data',
                  onTap: () => context.push('/more/sandbox'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── About / reset ──────────────────────────────────────────────
          GlassCard(
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About', style: _sectionStyle(theme)),
                const SizedBox(height: 12),
                Text(
                  '${settings.appName} is a 100% offline banking simulator. All data stays on this device — no cloud, no external APIs.',
                  style: TextStyle(fontSize: 12.5, color: theme.inkMuted, height: 1.5),
                ),
                const SizedBox(height: 18),
                OutlinedButton(
                  onPressed: () => _confirmWipe(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    foregroundColor: theme.danger,
                    side: BorderSide(color: theme.danger.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: const Text('Erase all data'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _sectionStyle(VaultaTheme theme) => TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: theme.ink,
        letterSpacing: -0.3,
      );

  void _editName(BuildContext context, String current) {
    final controller = TextEditingController(text: current);
    final theme = ref.read(vaultaThemeProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Your name'),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Save',
                theme: theme,
                onPressed: () async {
                  final name = controller.text.trim();
                  if (name.isEmpty) return;
                  await ref.read(settingsProvider.notifier).updateUserName(name);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editAppName(BuildContext context, String current) {
    final controller = TextEditingController(text: current);
    final theme = ref.read(vaultaThemeProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'App name',
                  hintText: 'e.g. Vaulta',
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Save',
                theme: theme,
                onPressed: () async {
                  final name = controller.text.trim();
                  if (name.isEmpty) return;
                  await ref.read(settingsProvider.notifier).updateAppName(name);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editCurrency(BuildContext context) {
    final theme = ref.read(vaultaThemeProvider);
    final settings = ref.read(settingsProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Display currency',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink),
              ),
              const SizedBox(height: 16),
              for (final code in CurrencyFormatter.supportedCodes)
                ListTile(
                  onTap: () async {
                    Haptics.selection();
                    await ref.read(settingsProvider.notifier).updateCurrency(code);
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  },
                  leading: Text(
                    CurrencyFormatter.symbolFor(code),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: theme.accent),
                  ),
                  title: Text(
                    '${CurrencyFormatter.labelFor(code)} ($code)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.ink),
                  ),
                  trailing: settings.currencyCode == code
                      ? Icon(Icons.check_rounded, color: theme.accent)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _editPin(BuildContext context) {
    final controller = TextEditingController();
    final theme = ref.read(vaultaThemeProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                style: TextStyle(color: theme.ink, fontWeight: FontWeight.w700, fontSize: 22, letterSpacing: 10),
                decoration: const InputDecoration(
                  labelText: 'New 4-digit PIN',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Save PIN',
                theme: theme,
                onPressed: () async {
                  final pin = controller.text.trim();
                  if (pin.length != 4) return;
                  await ref.read(settingsProvider.notifier).setPin(pin);
                  await ref.read(settingsProvider.notifier).setLockEnabled(true);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmWipe(BuildContext context) {
    final theme = ref.read(vaultaThemeProvider);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Erase all data?', style: TextStyle(color: theme.ink, fontWeight: FontWeight.w800)),
        content: Text(
          'This deletes every account, card, transaction, debt, invoice and preference on this device. There is no cloud copy — this cannot be undone.',
          style: TextStyle(color: theme.inkMuted, fontSize: 13.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: theme.danger),
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await ref.read(settingsProvider.notifier).resetAll();
              await ref.read(transactionsProvider.notifier).refresh();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All data erased. Restart onboarding.')),
                );
              }
            },
            child: const Text('Erase'),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final VaultaTheme theme;
  final VaultaThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.theme,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? theme.accent.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? theme.accent : theme.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            _ThemeSwatch(mode: mode),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode.label,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mode.description,
                    style: TextStyle(fontSize: 11.5, color: theme.inkMuted),
                  ),
                ],
              ),
            ),
            if (selected) Icon(Icons.check_circle_rounded, color: theme.accent, size: 22),
          ],
        ),
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  final VaultaThemeMode mode;

  const _ThemeSwatch({required this.mode});

  @override
  Widget build(BuildContext context) {
    final colors = switch (mode) {
      VaultaThemeMode.midnightGlass => const [Color(0xFF0A0E17), Color(0xFF2F74FF), Color(0xFF141A29)],
      VaultaThemeMode.minimalistLight => const [Color(0xFFF5F5F7), Color(0xFF18181B), Color(0xFFFFFFFF)],
      VaultaThemeMode.amoledObsidian => const [Color(0xFF000000), Color(0xFF3B82F6), Color(0xFF111318)],
      VaultaThemeMode.customAccent => const [Color(0xFF0A0E17), Color(0xFF10B981), Color(0xFF7C3AED)],
    };

    return SizedBox(
      width: 54,
      height: 54,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: colors[0],
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: colors[1], borderRadius: BorderRadius.circular(6)),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              width: 22,
              height: 12,
              decoration: BoxDecoration(color: colors[2], borderRadius: BorderRadius.circular(4)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final VaultaTheme theme;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _SettingTile({
    required this.theme,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: theme.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: theme.ink),
              ),
            ),
            Text(
              value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.inkMuted),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: theme.inkFaint),
          ],
        ),
      ),
    );
  }
}

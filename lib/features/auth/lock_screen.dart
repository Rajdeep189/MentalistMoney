import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/haptics.dart';
import '../../providers/router_refresh_provider.dart';
import '../../providers/settings_provider.dart';

/// App lock: 4-digit PIN pad with optional biometric unlock.
///
/// The PIN is stored as an iterated FNV hash in SharedPreferences —
/// demo-grade protection for a local simulator.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final StringBuffer _pin = StringBuffer();
  bool _shaking = false;
  bool _biometricAvailable = false;
  bool _authenticating = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final settings = ref.read(settingsProvider);
    if (!settings.biometricEnabled) return;
    final auth = LocalAuthentication();
    try {
      final supported = await auth.isDeviceSupported();
      final canCheck = await auth.canCheckBiometrics();
      if (mounted) {
        setState(() => _biometricAvailable = supported && canCheck);
      }
      if (supported && canCheck) {
        _tryBiometric();
      }
    } catch (_) {
      // Biometrics unavailable — PIN pad remains the fallback.
    }
  }

  Future<void> _tryBiometric() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    try {
      final ok = await LocalAuthentication().authenticate(
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (ok && mounted) _unlock();
    } catch (_) {
      // User cancelled or hardware error — stay on the PIN pad.
    } finally {
      if (mounted) setState(() => _authenticating = false);
    }
  }

  void _unlock() {
    Haptics.success();
    ref.read(sessionUnlockedProvider.notifier).state = true;
    ref.read(routerRefreshProvider).bump();
    if (mounted) context.go('/home');
  }

  void _press(String digit) {
    if (_pin.length >= 4) return;
    Haptics.light();
    setState(() => _pin.write(digit));
    if (_pin.length == 4) {
      final ok = ref.read(settingsProvider.notifier).verifyPin(_pin.toString());
      if (ok) {
        _unlock();
      } else {
        Haptics.error();
        setState(() => _shaking = true);
        Future<void>.delayed(const Duration(milliseconds: 450), () {
          if (mounted) {
            setState(() {
              _shaking = false;
              _pin.clear();
            });
          }
        });
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    Haptics.selection();
    setState(() {
      final current = _pin.toString();
      _pin.clear();
      _pin.write(current.substring(0, current.length - 1));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(vaultaThemeProvider);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      body: Stack(
        children: [
          MeshBackground(theme: theme),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 48),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [theme.accent, theme.accentSoft]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(Icons.lock_rounded, color: Colors.white, size: 34),
                ),
                const SizedBox(height: 20),
                Text(
                  'Welcome back, ${settings.userName.isEmpty ? 'friend' : settings.userName}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your PIN to unlock ${settings.appName}',
                  style: TextStyle(fontSize: 13.5, color: theme.inkMuted),
                ),
                const SizedBox(height: 28),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 40),
                  transform: _shaking
                      ? Matrix4.translationValues(8, 0, 0)
                      : Matrix4.identity(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 4; i++) ...[
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length ? theme.accent : theme.border,
                            border: Border.all(color: theme.border),
                          ),
                        ),
                        if (i < 3) const SizedBox(width: 18),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.6,
                    ),
                    itemBuilder: (context, index) {
                      if (index == 9) {
                        return _PadKey(
                          theme: theme,
                          label: _biometricAvailable ? 'bio' : '',
                          icon: _biometricAvailable ? Icons.fingerprint_rounded : null,
                          onTap: _biometricAvailable ? _tryBiometric : null,
                        );
                      }
                      if (index == 11) {
                        return _PadKey(
                          theme: theme,
                          label: '',
                          icon: Icons.backspace_rounded,
                          onTap: _backspace,
                        );
                      }
                      final digit = index < 9 ? '${index + 1}' : '0';
                      return _PadKey(
                        theme: theme,
                        label: digit,
                        onTap: () => _press(digit),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PadKey extends StatelessWidget {
  final dynamic theme;
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  const _PadKey({
    required this.theme,
    required this.label,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: theme.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.border),
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, size: 26, color: theme.ink)
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: theme.ink,
                  ),
                ),
        ),
      ),
    );
  }
}

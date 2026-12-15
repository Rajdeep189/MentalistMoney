import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import '../../providers/session_provider.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});
  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}
class _LockScreenState extends ConsumerState<LockScreen> with SingleTickerProviderStateMixin {
  String pin = '', message = 'Enter your MPIN';
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  final auth = LocalAuthentication();
  bool biometric = false;
  @override
  void initState() { super.initState(); checkBiometrics(); }
  Future<void> checkBiometrics() async { try { final available = await auth.canCheckBiometrics && (await auth.getAvailableBiometrics()).isNotEmpty; if (mounted) setState(() => biometric = available); } catch (_) { /* PIN remains available. */ } }
  Future<void> unlockBiometric() async { try { if (await auth.authenticate(localizedReason: 'Unlock your offline demo', options: const AuthenticationOptions(biometricOnly: true)) && mounted) ref.read(sessionProvider.notifier).unlock(); } catch (_) { if (mounted) setState(() => message = 'Biometrics unavailable. Use your MPIN.'); } }
  void tap(String digit) {
    HapticFeedback.selectionClick();
    if (pin.length >= 4) return;
    setState(() => pin += digit);
    if (pin.length == 4) {
      if (ref.read(sessionProvider.notifier).verify(pin)) { ref.read(sessionProvider.notifier).unlock(); }
      else { HapticFeedback.vibrate(); shake.forward(from: 0); setState(() { pin = ''; message = 'Incorrect MPIN. Try again.'; }); }
    }
  }
  @override
  void dispose() { shake.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(children: [
                  Icon(Icons.lock_outline_rounded, size: 44, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 24),
                  Text('Welcome back', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(message),
                  const SizedBox(height: 32),
                  AnimatedBuilder(
                    animation: shake,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(12 * (1 - shake.value) * math.sin(shake.value * math.pi * 6), 0),
                      child: child,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.all(8), width: 14, height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < pin.length ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant,
                        ),
                      )),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GridView.count(
                    shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3, childAspectRatio: 1.35,
                    children: [
                      for (final d in ['1','2','3','4','5','6','7','8','9']) _key(d, () => tap(d)),
                      biometric ? _key('◉', unlockBiometric) : const SizedBox(),
                      _key('0', () => tap('0')),
                      _key('⌫', () {
                        HapticFeedback.selectionClick();
                        if (pin.isNotEmpty) setState(() => pin = pin.substring(0, pin.length - 1));
                      }),
                    ],
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
  Widget _key(String text, VoidCallback onTap) => TextButton(onPressed: onTap, child: Text(text, style: const TextStyle(fontSize: 26)));
}

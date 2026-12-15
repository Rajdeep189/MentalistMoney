import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/database/local_prefs.dart';
import 'core/theme/bank_theme.dart';
import 'core/theme/mesh_background.dart';
import 'core/theme/theme_controller.dart';
import 'features/shell/main_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/auth/lock_screen.dart';
import 'features/services/action_screen.dart';
import 'features/transfer/send_money_hub.dart';
import 'features/transfer/qr_pay_screen.dart';
import 'features/transfer/receive_money_screen.dart';
import 'features/transfer/beneficiary_manager.dart';
import 'features/cards/cards_home_screen.dart';
import 'providers/session_provider.dart';
import 'features/settings/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final prefs = await LocalPrefs.open();
    runApp(ProviderScope(overrides: [localPrefsProvider.overrideWithValue(prefs)], child: const SimulatorApp()));
  } catch (_) {
    runApp(const MaterialApp(home: Scaffold(body: Center(child: Text('Could not open local preferences. Please restart the app.')))));
  }
}

final _router = GoRouter(routes: [
  GoRoute(path: '/', builder: (context, state) => const SessionGate(), routes: [
    GoRoute(path: 'settings', builder: (context, state) => const BankSettingsScreen()),
    GoRoute(path: 'action/:title', builder: (context, state) { final title = state.pathParameters['title'] ?? 'Services'; if (title == 'Send Money' || title == 'Self Transfer') return SendMoneyHub(key: ValueKey(title), initialMode: title == 'Self Transfer' ? 2 : 0); if (title == 'Scan & Pay') return const QrPayScreen(initialTab: 1); if (title == 'Receive') return const ReceiveMoneyScreen(); if (title == 'Cards') return const CardsHomeScreen(); return ActionScreen(title: title); }),
    GoRoute(path: 'beneficiaries', builder: (context, state) => const BeneficiaryManager()),
    GoRoute(path: 'qr', builder: (context, state) => const QrPayScreen()),
    GoRoute(path: 'receive', builder: (context, state) => const ReceiveMoneyScreen()),
    GoRoute(path: 'cards', builder: (context, state) => const CardsHomeScreen()),
  ]),
]);

class SimulatorApp extends ConsumerWidget {
  const SimulatorApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(themeControllerProvider);
    return MaterialApp.router(
      title: appearance.bankName,
      debugShowCheckedModeBanner: false,
      theme: BankTheme.build(appearance),
      builder: (context, child) => MeshBackground(
        style: appearance.style,
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: _router,
    );
  }
}

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.setup) return const OnboardingScreen();
    if (session.locked) return const LockScreen();
    return const MainShell();
  }
}

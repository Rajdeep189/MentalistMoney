import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/lock_screen.dart';
import '../../features/cards/cards_screen.dart';
import '../../features/debts/debts_screen.dart';
import '../../features/deposits/deposits_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/transactions_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/invoices/invoices_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/receipt/receipt_screen.dart';
import '../../features/sandbox/sandbox_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/transfer/transfer_screen.dart';
import '../../providers/router_refresh_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/vaulta_scaffold.dart';

/// Vaulta navigation graph.
///
/// - `/onboarding` and `/lock` sit outside the shell.
/// - The shell hosts 5 branches: Home, Cards, Transfer, Insights, More.
/// - `/receipt/:id` is a full-screen overlay route.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final settings = ref.read(settingsProvider);
      final unlocked = ref.read(sessionUnlockedProvider);
      final location = state.matchedLocation;

      // Still hydrating preferences — hold on the onboarding splash.
      if (!settings.isLoaded) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      if (!settings.onboardingDone) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      if (settings.lockEnabled && !unlocked && location != '/lock') {
        return '/lock';
      }

      if (location == '/onboarding' || location == '/lock') {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => const MaterialPage(
          child: OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: '/lock',
        pageBuilder: (context, state) => const MaterialPage(
          child: LockScreen(),
        ),
      ),
      GoRoute(
        path: '/receipt/:id',
        pageBuilder: (context, state) => MaterialPage(
          child: ReceiptScreen(transactionId: int.parse(state.pathParameters['id'] ?? '0')),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            VaultaScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (context, state) => const MaterialPage(
                  child: HomeScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'transactions',
                    pageBuilder: (context, state) => const MaterialPage(
                      child: TransactionsScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cards',
                pageBuilder: (context, state) => const MaterialPage(
                  child: CardsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transfer',
                pageBuilder: (context, state) => const MaterialPage(
                  child: TransferScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                pageBuilder: (context, state) => const MaterialPage(
                  child: InsightsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                pageBuilder: (context, state) => const MaterialPage(
                  child: SettingsScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'debts',
                    pageBuilder: (context, state) => const MaterialPage(
                      child: DebtsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'invoices',
                    pageBuilder: (context, state) => const MaterialPage(
                      child: InvoicesScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'deposits',
                    pageBuilder: (context, state) => const MaterialPage(
                      child: DepositsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'sandbox',
                    pageBuilder: (context, state) => const MaterialPage(
                      child: SandboxScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

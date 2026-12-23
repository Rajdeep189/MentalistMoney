import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/home_screen.dart';
import '../../features/match/match_detail_screen.dart';
import '../../features/match/match_setup_screen.dart';
import '../../features/match/result_screen.dart';
import '../../features/match/scoring_screen.dart';
import '../../features/match/toss_screen.dart';
import '../../features/matches/matches_screen.dart';
import '../../features/settings/about_screen.dart';
import '../../features/settings/appearance_screen.dart';
import '../../features/settings/data_screen.dart';
import '../../features/settings/extras_screen.dart';
import '../../features/settings/match_settings_screen.dart';
import '../../features/settings/navigation_settings_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/stats/stats_screen.dart';
import '../../features/teams/player_detail_screen.dart';
import '../../features/teams/team_detail_screen.dart';
import '../../features/teams/teams_screen.dart';
import '../widgets/app_shell.dart';

/// Navigation graph: 5 shell branches + full-screen match flow routes.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/new-match',
        pageBuilder: (context, state) =>
            const MaterialPage(child: MatchSetupScreen()),
      ),
      GoRoute(
        path: '/toss',
        pageBuilder: (context, state) => const MaterialPage(child: TossScreen()),
      ),
      GoRoute(
        path: '/scoring',
        pageBuilder: (context, state) =>
            const MaterialPage(child: ScoringScreen()),
      ),
      GoRoute(
        path: '/result',
        pageBuilder: (context, state) =>
            const MaterialPage(child: ResultScreen()),
      ),
      GoRoute(
        path: '/match/:id',
        pageBuilder: (context, state) => MaterialPage(
          child: MatchDetailScreen(
            matchId: int.parse(state.pathParameters['id'] ?? '0'),
          ),
        ),
      ),
      GoRoute(
        path: '/player/:id',
        pageBuilder: (context, state) => MaterialPage(
          child: PlayerDetailScreen(
            playerId: int.parse(state.pathParameters['id'] ?? '0'),
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              pageBuilder: (context, state) =>
                  const MaterialPage(child: HomeScreen()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/matches',
              pageBuilder: (context, state) =>
                  const MaterialPage(child: MatchesScreen()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/teams',
              pageBuilder: (context, state) =>
                  const MaterialPage(child: TeamsScreen()),
              routes: [
                GoRoute(
                  path: ':id',
                  pageBuilder: (context, state) => MaterialPage(
                    child: TeamDetailScreen(
                      teamId: int.parse(state.pathParameters['id'] ?? '0'),
                    ),
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/stats',
              pageBuilder: (context, state) =>
                  const MaterialPage(child: StatsScreen()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              pageBuilder: (context, state) =>
                  const MaterialPage(child: SettingsScreen()),
              routes: [
                GoRoute(
                  path: 'appearance',
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: AppearanceScreen()),
                ),
                GoRoute(
                  path: 'navigation',
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: NavigationSettingsScreen()),
                ),
                GoRoute(
                  path: 'match',
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: MatchSettingsScreen()),
                ),
                GoRoute(
                  path: 'data',
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: DataScreen()),
                ),
                GoRoute(
                  path: 'extras',
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: ExtrasScreen()),
                ),
                GoRoute(
                  path: 'about',
                  pageBuilder: (context, state) =>
                      const MaterialPage(child: AboutScreen()),
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
});

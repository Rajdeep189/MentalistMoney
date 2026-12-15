import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/theme_controller.dart';
import 'providers/settings_provider.dart';

/// Global scroll behavior: every scrollable uses iOS-style bouncing physics
/// per the design system (60/120fps-friendly overscroll).
class BouncingScrollBehavior extends ScrollBehavior {
  const BouncingScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
}

/// Vaulta root widget: live theme + router + localized formatting.
class VaultaApp extends ConsumerWidget {
  const VaultaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: settings.appName,
      debugShowCheckedModeBanner: false,
      theme: theme.toThemeData(),
      routerConfig: router,
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: const BouncingScrollBehavior(),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}

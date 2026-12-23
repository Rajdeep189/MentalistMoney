import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance.dart';

/// Cricket Scorer Pro root: live Material You theming + router.
class CricketApp extends ConsumerWidget {
  const CricketApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final router = ref.watch(routerProvider);

    // Keep the context-free brightness helper in sync with the platform.
    PlatformDispatcherBrightness.sync(MediaQuery.of(context));

    return MaterialApp.router(
      title: 'Cricket Scorer',
      debugShowCheckedModeBanner: false,
      themeMode: themeModeOf(appearance),
      theme: AppTheme.of(appearance, Brightness.light),
      darkTheme: AppTheme.of(appearance, Brightness.dark),
      routerConfig: router,
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: const _BouncingScrollBehavior(),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}

class _BouncingScrollBehavior extends ScrollBehavior {
  const _BouncingScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
}

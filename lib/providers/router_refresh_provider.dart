import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A [ChangeNotifier] used as the go_router `refreshListenable`.
///
/// Settings / session changes call [bump] so the router re-evaluates its
/// redirect (onboarding → home, lock → home) without recreating the router
/// (which would reset the navigation stack).
class RouterRefreshNotifier extends ChangeNotifier {
  void bump() => notifyListeners();
}

final routerRefreshProvider = Provider<RouterRefreshNotifier>(
  (ref) => RouterRefreshNotifier(),
);

/// Whether the app lock has been satisfied this session.
final sessionUnlockedProvider = StateProvider<bool>((ref) => false);

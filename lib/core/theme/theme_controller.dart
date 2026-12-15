import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/prefs_service.dart';
import 'app_themes.dart';

/// Immutable theme state: which of the 4 themes + which accent preset.
class ThemeState {
  final VaultaThemeMode mode;
  final String accentId;

  const ThemeState({
    this.mode = VaultaThemeMode.midnightGlass,
    this.accentId = AccentPresets.cobalt.id,
  });

  ThemeState copyWith({VaultaThemeMode? mode, String? accentId}) {
    return ThemeState(
      mode: mode ?? this.mode,
      accentId: accentId ?? this.accentId,
    );
  }

  AccentPreset get accent => AccentPresets.byId(accentId);

  /// The fully-resolved design tokens for the current selection.
  VaultaTheme get resolved => AppThemes.resolve(mode, accent);
}

/// Persists theme + accent choices to SharedPreferences and exposes them
/// as Riverpod state so the whole app re-themes live.
class ThemeController extends StateNotifier<ThemeState> {
  ThemeController() : super(const ThemeState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = PrefsService.instance;
    state = ThemeState(mode: prefs.themeMode, accentId: prefs.accentId);
  }

  Future<void> setMode(VaultaThemeMode mode) async {
    state = state.copyWith(mode: mode);
    await PrefsService.instance.setThemeMode(mode);
  }

  Future<void> setAccent(String accentId) async {
    state = state.copyWith(accentId: accentId);
    await PrefsService.instance.setAccentId(accentId);
  }
}

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemeState>(
  (ref) => ThemeController(),
);

/// Convenience provider for the resolved [VaultaTheme] tokens.
final vaultaThemeProvider = Provider<VaultaTheme>(
  (ref) => ref.watch(themeControllerProvider).resolved,
);

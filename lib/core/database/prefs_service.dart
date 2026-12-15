import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_themes.dart';

/// Thin, typed wrapper around [SharedPreferences].
///
/// Stores only lightweight preferences (onboarding flag, user/app names,
/// currency, theme, security toggles). All money data lives in SQLite.
class PrefsService {
  static final PrefsService _instance = PrefsService._();
  static PrefsService get instance => _instance;

  PrefsService._();

  SharedPreferences? _prefs;

  /// Must be awaited once from `main()` before `runApp`.
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('PrefsService.init() must be called before use.');
    }
    return prefs;
  }

  // ---- Keys ---------------------------------------------------------------
  static const _kOnboardingDone = 'onboarding_done';
  static const _kUserName = 'user_name';
  static const _kAppName = 'app_name';
  static const _kCurrencyCode = 'currency_code';
  static const _kThemeMode = 'theme_mode';
  static const _kAccentId = 'accent_id';
  static const _kLockEnabled = 'lock_enabled';
  static const _kBiometricEnabled = 'biometric_enabled';
  static const _kPinHash = 'pin_hash';
  static const _kNotificationsEnabled = 'notifications_enabled';

  // ---- Onboarding / identity ---------------------------------------------
  bool get onboardingDone => _p.getBool(_kOnboardingDone) ?? false;
  Future<void> setOnboardingDone(bool value) =>
      _p.setBool(_kOnboardingDone, value);

  String get userName => _p.getString(_kUserName) ?? '';
  Future<void> setUserName(String value) => _p.setString(_kUserName, value);

  /// The app is named "Vaulta" by default but the user can rename it.
  String get appName => _p.getString(_kAppName) ?? 'Vaulta';
  Future<void> setAppName(String value) => _p.setString(_kAppName, value);

  // ---- Currency ------------------------------------------------------------
  String get currencyCode => _p.getString(_kCurrencyCode) ?? 'INR';
  Future<void> setCurrencyCode(String value) =>
      _p.setString(_kCurrencyCode, value);

  // ---- Theme ---------------------------------------------------------------
  VaultaThemeMode get themeMode {
    final raw = _p.getString(_kThemeMode);
    if (raw == null) return VaultaThemeMode.midnightGlass;
    for (final mode in VaultaThemeMode.values) {
      if (mode.name == raw) return mode;
    }
    return VaultaThemeMode.midnightGlass;
  }

  Future<void> setThemeMode(VaultaThemeMode mode) =>
      _p.setString(_kThemeMode, mode.name);

  String get accentId => _p.getString(_kAccentId) ?? AccentPresets.cobalt.id;
  Future<void> setAccentId(String value) => _p.setString(_kAccentId, value);

  // ---- Security --------------------------------------------------------------
  bool get lockEnabled => _p.getBool(_kLockEnabled) ?? false;
  Future<void> setLockEnabled(bool value) =>
      _p.setBool(_kLockEnabled, value);

  bool get biometricEnabled => _p.getBool(_kBiometricEnabled) ?? false;
  Future<void> setBiometricEnabled(bool value) =>
      _p.setBool(_kBiometricEnabled, value);

  String? get pinHash => _p.getString(_kPinHash);
  Future<void> setPinHash(String? value) async {
    if (value == null) {
      await _p.remove(_kPinHash);
    } else {
      await _p.setString(_kPinHash, value);
    }
  }

  // ---- Notifications -----------------------------------------------------------
  bool get notificationsEnabled => _p.getBool(_kNotificationsEnabled) ?? true;
  Future<void> setNotificationsEnabled(bool value) =>
      _p.setBool(_kNotificationsEnabled, value);

  /// Demo-grade PIN hash (FNV-1a 32-bit, iterated). This is a local
  /// simulator — the hash only guards casual access on the device.
  static String hashPin(String pin) {
    var hash = 0x811C9DC5;
    const prime = 0x01000193;
    for (var round = 0; round < 64; round++) {
      for (final unit in pin.codeUnits) {
        hash ^= unit;
        hash = (hash * prime) & 0xFFFFFFFF;
      }
      hash ^= round;
      hash = (hash * prime) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// Wipes every preference (used by the Sandbox "wipe all" action).
  Future<void> clearAll() => _p.clear();
}

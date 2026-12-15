import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/db_helper.dart';
import '../core/database/prefs_service.dart';
import 'router_refresh_provider.dart';

/// App-wide settings state (identity, currency, security, notifications).
class AppSettings {
  final String appName;
  final String userName;
  final String currencyCode;
  final bool onboardingDone;
  final bool lockEnabled;
  final bool biometricEnabled;
  final bool pinSet;
  final bool notificationsEnabled;
  final bool isLoaded;

  const AppSettings({
    this.appName = 'Vaulta',
    this.userName = '',
    this.currencyCode = 'INR',
    this.onboardingDone = false,
    this.lockEnabled = false,
    this.biometricEnabled = false,
    this.pinSet = false,
    this.notificationsEnabled = true,
    this.isLoaded = false,
  });

  AppSettings copyWith({
    String? appName,
    String? userName,
    String? currencyCode,
    bool? onboardingDone,
    bool? lockEnabled,
    bool? biometricEnabled,
    bool? pinSet,
    bool? notificationsEnabled,
    bool? isLoaded,
  }) {
    return AppSettings(
      appName: appName ?? this.appName,
      userName: userName ?? this.userName,
      currencyCode: currencyCode ?? this.currencyCode,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      lockEnabled: lockEnabled ?? this.lockEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinSet: pinSet ?? this.pinSet,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._ref) : super(const AppSettings()) {
    _load();
  }

  final Ref _ref;

  void _bumpRouter() => _ref.read(routerRefreshProvider).bump();

  Future<void> _load() async {
    final prefs = PrefsService.instance;
    state = AppSettings(
      appName: prefs.appName,
      userName: prefs.userName,
      currencyCode: prefs.currencyCode,
      onboardingDone: prefs.onboardingDone,
      lockEnabled: prefs.lockEnabled,
      biometricEnabled: prefs.biometricEnabled,
      pinSet: prefs.pinHash != null,
      notificationsEnabled: prefs.notificationsEnabled,
      isLoaded: true,
    );
    _bumpRouter();
  }

  Future<void> completeOnboarding({
    required String userName,
    required String currencyCode,
  }) async {
    final prefs = PrefsService.instance;
    await prefs.setUserName(userName);
    await prefs.setCurrencyCode(currencyCode);
    await prefs.setOnboardingDone(true);
    state = state.copyWith(
      userName: userName,
      currencyCode: currencyCode,
      onboardingDone: true,
    );
    _bumpRouter();
  }

  Future<void> updateUserName(String name) async {
    await PrefsService.instance.setUserName(name);
    state = state.copyWith(userName: name);
  }

  Future<void> updateAppName(String name) async {
    await PrefsService.instance.setAppName(name);
    state = state.copyWith(appName: name);
  }

  Future<void> updateCurrency(String code) async {
    await PrefsService.instance.setCurrencyCode(code);
    state = state.copyWith(currencyCode: code);
  }

  Future<void> setPin(String pin) async {
    await PrefsService.instance.setPinHash(PrefsService.hashPin(pin));
    state = state.copyWith(pinSet: true);
  }

  Future<void> clearPin() async {
    await PrefsService.instance.setPinHash(null);
    state = state.copyWith(pinSet: false);
  }

  bool verifyPin(String pin) {
    final stored = PrefsService.instance.pinHash;
    if (stored == null) return false;
    return stored == PrefsService.hashPin(pin);
  }

  Future<void> setLockEnabled(bool value) async {
    await PrefsService.instance.setLockEnabled(value);
    state = state.copyWith(lockEnabled: value);
    _bumpRouter();
  }

  Future<void> setBiometricEnabled(bool value) async {
    await PrefsService.instance.setBiometricEnabled(value);
    state = state.copyWith(biometricEnabled: value);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    await PrefsService.instance.setNotificationsEnabled(value);
    state = state.copyWith(notificationsEnabled: value);
  }

  /// Erases every local record and preference, returning the app to
  /// the onboarding flow with a clean slate.
  Future<void> resetAll() async {
    await DbHelper.instance.wipeAll();
    await PrefsService.instance.clearAll();
    state = const AppSettings(isLoaded: true);
    _bumpRouter();
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(ref),
);

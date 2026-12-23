import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Typed SharedPreferences wrapper. All state lives on-device only.
class PrefsService {
  PrefsService._();
  static final PrefsService instance = PrefsService._();

  SharedPreferences? _p;

  Future<void> init() async {
    _p ??= await SharedPreferences.getInstance();
  }

  // ---- Appearance ---------------------------------------------------------
  static const _kAppearance = 'appearance_json';

  String? get appearanceJson => _p?.getString(_kAppearance);
  Future<void> setAppearanceJson(String value) async => _p?.setString(_kAppearance, value);

  // ---- Match settings ----------------------------------------------------
  static const _kMatchSettings = 'match_settings_json';

  String? get matchSettingsJson => _p?.getString(_kMatchSettings);
  Future<void> setMatchSettingsJson(String value) async =>
      _p?.setString(_kMatchSettings, value);

  // ---- Toss cheat (Extras) -----------------------------------------------
  static const _kTossCheat = 'toss_cheat_json';

  String? get tossCheatJson => _p?.getString(_kTossCheat);
  Future<void> setTossCheatJson(String value) async => _p?.setString(_kTossCheat, value);

  // ---- Updates catalog ---------------------------------------------------
  static const _kSeenUpdates = 'seen_updates';

  List<String> get seenUpdates =>
      (_p?.getStringList(_kSeenUpdates) ?? const []).toList();
  Future<void> setSeenUpdates(List<String> value) async =>
      _p?.setStringList(_kSeenUpdates, value);

  // ---- Sample data -------------------------------------------------------
  static const _kSampleActive = 'sample_data_active';

  bool get sampleDataActive => _p?.getBool(_kSampleActive) ?? false;
  Future<void> setSampleDataActive(bool value) async =>
      _p?.setBool(_kSampleActive, value);

  // ---- Misc ---------------------------------------------------------------
  static const _kWhatsNewShown = 'whats_new_shown';

  bool get whatsNewShown => _p?.getBool(_kWhatsNewShown) ?? false;
  Future<void> setWhatsNewShown(bool value) async => _p?.setBool(_kWhatsNewShown, value);

  Future<void> clearAll() async => _p?.clear();

  /// Simple JSON helpers shared by the settings notifiers.
  static Map<String, Object?>? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) {
      return null;
    }
  }

  static String encode(Map<String, Object?> map) => jsonEncode(map);
}

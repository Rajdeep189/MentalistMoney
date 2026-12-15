import 'package:shared_preferences/shared_preferences.dart';

/// Preferences are reserved for local presentation/session settings. Financial
/// records belong in SQLite; this service never reads or writes the network.
class PrefsService {
  PrefsService(this._preferences);

  final SharedPreferences _preferences;

  static Future<PrefsService> open() async =>
      PrefsService(await SharedPreferences.getInstance());

  String? getString(String key) => _preferences.getString(key);
  bool? getBool(String key) => _preferences.getBool(key);
  int? getInt(String key) => _preferences.getInt(key);

  Future<void> setString(String key, String value) async {
    if (!await _preferences.setString(key, value)) {
      throw StateError('Unable to persist preference: $key');
    }
  }

  Future<void> setBool(String key, bool value) async {
    if (!await _preferences.setBool(key, value)) {
      throw StateError('Unable to persist preference: $key');
    }
  }

  Future<void> setInt(String key, int value) async {
    if (!await _preferences.setInt(key, value)) {
      throw StateError('Unable to persist preference: $key');
    }
  }

  Future<void> remove(String key) async {
    if (!await _preferences.remove(key)) {
      throw StateError('Unable to remove preference: $key');
    }
  }
}

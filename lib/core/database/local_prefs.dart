import 'package:shared_preferences/shared_preferences.dart';

/// Only presentation preferences are stored here; financial data lives in SQLite.
class LocalPrefs {
  LocalPrefs(this._prefs);
  final SharedPreferences _prefs;

  static Future<LocalPrefs> open() async => LocalPrefs(await SharedPreferences.getInstance());
  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) async {
    if (!await _prefs.setString(key, value)) {
      throw StateError('Unable to persist preference: $key');
    }
  }
}

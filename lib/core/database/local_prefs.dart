import 'package:shared_preferences/shared_preferences.dart';

import 'prefs_service.dart';

/// Backwards-compatible local preference service used by existing providers.
class LocalPrefs extends PrefsService {
  LocalPrefs(SharedPreferences preferences) : super(preferences);

  static Future<LocalPrefs> open() async =>
      LocalPrefs(await SharedPreferences.getInstance());
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/database/prefs_service.dart';

/// Cricket Scorer Pro bootstrap — 100% on-device.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PrefsService.instance.init();
  runApp(const ProviderScope(child: CricketApp()));
}

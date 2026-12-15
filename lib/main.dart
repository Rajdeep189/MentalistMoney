import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/database/prefs_service.dart';
import 'core/services/notification_service.dart';

/// Vaulta bootstrap.
///
/// 100% offline: preferences + SQLite are initialized locally, then the
/// app starts clean — no network, no cloud, no seeded demo data.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await PrefsService.instance.init();
  await NotificationService.instance.init();

  runApp(const ProviderScope(child: VaultaApp()));
}

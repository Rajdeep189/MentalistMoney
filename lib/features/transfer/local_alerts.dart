import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class LocalAlerts {
  LocalAlerts._();
  static final instance = LocalAlerts._();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> initialize() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await _plugin.initialize(settings);
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    _ready = true;
  }
  Future<void> credited({required String title, required String body, required int delaySeconds}) async {
    await initialize();
    const details = NotificationDetails(android: AndroidNotificationDetails('demo_credits', 'Demo credits', channelDescription: 'Offline simulated incoming credits', importance: Importance.high, priority: Priority.high, icon: '@mipmap/ic_launcher'));
    if (delaySeconds == 0) {
      await _plugin.show(DateTime.now().millisecondsSinceEpoch ~/ 1000, title, body, details);
    } else {
      await _plugin.zonedSchedule(DateTime.now().millisecondsSinceEpoch ~/ 1000, title, body, tz.TZDateTime.now(tz.local).add(Duration(seconds: delaySeconds)), details, androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
    }
  }
}

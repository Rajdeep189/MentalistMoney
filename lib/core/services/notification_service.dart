import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../models/invoice_item.dart';

/// Local notifications for Vaulta — invoice reminders and payment confirmations.
///
/// Everything is scheduled on-device; no server ever sees a notification.
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    final granted = await android.requestPermission();
    return granted ?? true;
  }

  /// Schedules an invoice due-date reminder (9:00 AM on the due date).
  Future<void> scheduleInvoiceReminder(InvoiceItem invoice) async {
    if (!_initialized) return;
    final due = invoice.dueDate;
    final scheduled = tz.TZDateTime(
      tz.local,
      due.year,
      due.month,
      due.day,
      9,
    );
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'invoice_reminders',
        'Invoice reminders',
        channelDescription: 'Reminders for pending invoices',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      invoice.id ?? invoice.invoiceCode.hashCode,
      'Invoice ${invoice.invoiceCode} is due',
      invoice.autoReminderNote.isNotEmpty
          ? invoice.autoReminderNote
          : 'Tap to review and pay.',
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelInvoiceReminder(int notificationId) async {
    if (!_initialized) return;
    await _plugin.cancel(notificationId);
  }

  /// Immediate confirmation toast (e.g. after a transfer settles).
  Future<void> showConfirmation(String title, String body) async {
    if (!_initialized) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'payment_confirmations',
        'Payment confirmations',
        channelDescription: 'Confirmations for payments made in Vaulta',
        importance: Importance.default,
        priority: Priority.default,
      ),
    );
    await _plugin.show(0, title, body, details);
  }
}

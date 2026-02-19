import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Notifications not supported on web; safely no-op.
    if (kIsWeb) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    // Create a default channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'beam_reminders',
      'Beam Reminders',
      description: 'Reminders for daily habits',
      importance: Importance.defaultImportance,
    );
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(channel);

    // Ask notification permission on Android 13+
    if (defaultTargetPlatform == TargetPlatform.android) {
      await Permission.notification.request();
    }
  }

  Future<void> showInstant({required String title, required String body}) async {
    if (kIsWeb) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails('beam_reminders', 'Beam Reminders', priority: Priority.defaultPriority),
    );
    await _plugin.show(DateTime.now().millisecondsSinceEpoch ~/ 1000, title, body, details);
  }

  Future<void> scheduleDailyReminder({
    required int id,
    required String hhmm, // format HH:mm
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    final parts = hhmm.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 9 : 9;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final now = DateTime.now();
    final scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    final tz.TZDateTime first = tz.TZDateTime.from(scheduled.isAfter(now) ? scheduled : scheduled.add(const Duration(days: 1)), tz.local);

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'beam_reminders',
        'Beam Reminders',
        priority: Priority.defaultPriority,
        importance: Importance.defaultImportance,
      ),
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      first,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel(int id) async {
    if (kIsWeb) return;
    await _plugin.cancel(id);
  }
}

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import '../data/models.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    if (kIsWeb) return;
    debugPrint('Initializing NotificationService...');
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint('Notification tapped: ${details.payload}');
      },
    );

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'beam_reminders',
      'Beam Reminders',
      description: 'Reminders for daily habits',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(channel);

    // Request exact alarm permission on Android 12+
    if (defaultTargetPlatform == TargetPlatform.android) {
      final bool? granted = await android?.requestExactAlarmsPermission();
      debugPrint('Exact alarms permission granted: $granted');
    }

    debugPrint('Notification channel created.');

    if (defaultTargetPlatform == TargetPlatform.android) {
      final status = await Permission.notification.request();
      debugPrint('Notification permission status: $status');
    }
  }

  Future<void> scheduleHabitReminders(Habit habit) async {
    if (kIsWeb || habit.reminderTime == null || habit.id == null) return;

    // First cancel existing for this habit
    await cancelHabitReminders(habit.id!);

    final parts = habit.reminderTime!.split(':');
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute =
        int.tryParse(parts.isNotEmpty && parts.length > 1 ? parts[1] : '0') ??
        0;

    final days = habit.daysOfWeek.isEmpty
        ? [1, 2, 3, 4, 5, 6, 7]
        : habit.daysOfWeek;

    for (final day in days) {
      final id = _getNotificationId(habit.id!, day);
      await _scheduleDaily(
        id: id,
        hour: hour,
        minute: minute,
        dayOfWeek: day,
        title: 'Time for ${habit.name}',
        body: 'Keep your streak alive! Tap to complete.',
      );
    }
  }

  Future<void> cancelHabitReminders(int habitId) async {
    if (kIsWeb) return;
    for (int day = 1; day <= 7; day++) {
      await _plugin.cancel(_getNotificationId(habitId, day));
    }
  }

  int _getNotificationId(int habitId, int dayOfWeek) {
    // Unique ID for each habit + day combination
    return habitId * 10 + dayOfWeek;
  }

  Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required int dayOfWeek,
    required String title,
    required String body,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Find the next occurrence of this day of week
    while (scheduledDate.weekday != dayOfWeek || scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    debugPrint(
      '🕒 Scheduling notification ID $id for "$title" at $scheduledDate (Day: $dayOfWeek)',
    );

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'beam_reminders',
        'Beam Reminders',
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'Habit Reminder',
        styleInformation: BigTextStyleInformation(''),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      debugPrint('✅ Successfully scheduled ID $id');
    } catch (e) {
      debugPrint('⚠️ Exact alarm failed (ID $id), falling back to inexact: $e');
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  Future<void> scheduleTestInTenSeconds() async {
    final now = tz.TZDateTime.now(tz.local);
    final scheduledDate = now.add(const Duration(seconds: 10));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'beam_reminders',
        'Beam Reminders',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.zonedSchedule(
      998,
      'Test Delayed',
      'This came 10 seconds later! 🚀',
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    debugPrint('Scheduled test for $scheduledDate');
  }

  Future<void> showTestNotification() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'beam_reminders',
        'Beam Reminders',
        importance: Importance.max,
        priority: Priority.high,
        fullScreenIntent: true,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(999, 'Test Notification', 'It works! 🎉', details);
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }
}

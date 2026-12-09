import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Manila'));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );
      await _plugin.initialize(settings: initSettings);
    } catch (e) {
      debugPrint('Notification init skipped: $e');
    }
  }

  Future<void> scheduleDailyDrawAlerts({required bool enabled, required bool isTagalog}) async {
    await init();
    try {
      await _plugin.cancelAll();
      if (!enabled) return;

      final drawHours = [14, 17, 21]; // 2:00 PM, 5:00 PM, 9:00 PM
      for (var i = 0; i < drawHours.length; i++) {
        final hour = drawHours[i];
        final scheduled = _nextInstanceOfTime(hour, 5);
        final title = isTagalog
            ? 'May Bagong Resulta ng PCSO Lotto!'
            : 'New PCSO Lotto Results Ready!';
        final body = isTagalog
            ? 'Buksan ang SwerteCheck para makita ang ${hour == 14 ? "2:00 PM" : hour == 17 ? "5:00 PM" : "9:00 PM"} draw.'
            : 'Open SwerteCheck to check the ${hour == 14 ? "2:00 PM" : hour == 17 ? "5:00 PM" : "9:00 PM"} draw and your saved numbers.';

        await _plugin.zonedSchedule(
          id: 100 + i,
          title: title,
          body: body,
          scheduledDate: scheduled,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'swertecheck_draws',
              'PCSO Draw Alerts',
              channelDescription: 'Alerts after 2 PM, 5 PM, and 9 PM PCSO draws',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (e) {
      debugPrint('Notification schedule skipped: $e');
    }
  }

  Future<void> showMatchAlert({required String title, required String body}) async {
    await init();
    try {
      await _plugin.show(
        id: 201,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'swertecheck_matches',
            'Ticket Match Alerts',
            channelDescription: 'Alerts when your saved numbers match a PCSO draw',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Notification show skipped: $e');
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

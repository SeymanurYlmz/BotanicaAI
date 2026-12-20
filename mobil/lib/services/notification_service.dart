import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _wateringChannel = NotificationDetails(
    android: AndroidNotificationDetails(
      'watering',
      'Sulama hatirlaticilari',
      channelDescription: 'Bitki sulama gunlerinde gonderilir',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static const _factChannel = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_fact',
      'Gunluk bitki bilgisi',
      channelDescription: 'Her gun bir ilginc bitki bilgisi',
      importance: Importance.defaultImportance,
    ),
  );

  Future<void> init() async {
    tzdata.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
        const InitializationSettings(android: android));
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleWatering({
    required int plantId,
    required String plantName,
    required DateTime dueDate,
    int hour = 9,
    int minute = 0,
  }) async {
    var when =
        DateTime(dueDate.year, dueDate.month, dueDate.day, hour, minute);
    if (when.isBefore(DateTime.now())) {
      when = DateTime.now().add(const Duration(minutes: 1));
    }
    await _plugin.zonedSchedule(
      plantId,
      'Sulama zamani',
      '$plantName sulanmayi bekliyor',
      tz.TZDateTime.from(when, tz.local),
      _wateringChannel,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> showTest() async {
    await _plugin.show(
        9999, 'BotanicaAI', 'Bildirimler calisiyor', _factChannel);
  }

  Future<void> cancel(int id) => _plugin.cancel(id);
  Future<void> cancelAll() => _plugin.cancelAll();
}
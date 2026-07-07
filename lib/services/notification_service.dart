import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:one_minute/models/notification_settings.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class DailyNotificationRequest {
  const DailyNotificationRequest({
    required this.id,
    required this.body,
    required this.androidIcon,
    required this.hour,
    required this.minute,
  });

  final int id;
  final String body;
  final String androidIcon;
  final int hour;
  final int minute;
}

class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    Future<void> Function()? initializeCallback,
    Future<bool> Function()? requestPermissionCallback,
    Future<void> Function(DailyNotificationRequest request)? scheduleCallback,
    Future<void> Function(int id)? cancelCallback,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _initializeOverride = initializeCallback,
       _requestPermissionOverride = requestPermissionCallback,
       _scheduleOverride = scheduleCallback,
       _cancelOverride = cancelCallback;

  static const notificationId = 1;
  static const notificationBody = '1分後には、やめていい。';
  static const androidNotificationIcon = 'ic_notification';
  static const _channelId = 'daily_one_minute';
  static const _channelName = '1分だけ！';
  static const _channelDescription = '1日1回の通知';
  static const androidInitializationSettings = AndroidInitializationSettings(
    androidNotificationIcon,
  );
  static const androidNotificationDetails = AndroidNotificationDetails(
    _channelId,
    _channelName,
    icon: androidNotificationIcon,
    channelDescription: _channelDescription,
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<void> Function()? _initializeOverride;
  final Future<bool> Function()? _requestPermissionOverride;
  final Future<void> Function(DailyNotificationRequest request)?
  _scheduleOverride;
  final Future<void> Function(int id)? _cancelOverride;

  Future<void> initialize() async {
    final initializeOverride = _initializeOverride;
    if (initializeOverride != null) {
      await initializeOverride();
      return;
    }

    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidInitializationSettings,
        iOS: IOSInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<bool> requestPermission() async {
    final requestPermissionOverride = _requestPermissionOverride;
    if (requestPermissionOverride != null) {
      return requestPermissionOverride();
    }

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }

    return true;
  }

  Future<void> scheduleDaily(NotificationSettings settings) async {
    if (!settings.enabled || !settings.hasValidTime) {
      throw ArgumentError('有効な通知設定が必要です。');
    }

    final request = DailyNotificationRequest(
      id: notificationId,
      body: notificationBody,
      androidIcon: androidNotificationIcon,
      hour: settings.hour,
      minute: settings.minute,
    );
    final scheduleOverride = _scheduleOverride;
    if (scheduleOverride != null) {
      await cancelDaily();
      await scheduleOverride(request);
      return;
    }

    await _configureTimeZone();
    await cancelDaily();

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      settings.hour,
      settings.minute,
    );
    if (!scheduledDate.isAfter(now)) {
      scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        settings.hour,
        settings.minute,
      );
    }

    await _plugin.zonedSchedule(
      id: notificationId,
      body: notificationBody,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: androidNotificationDetails,
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDaily() async {
    final cancelOverride = _cancelOverride;
    if (cancelOverride != null) {
      await cancelOverride(notificationId);
      return;
    }
    await _plugin.cancel(id: notificationId);
  }

  Future<void> _configureTimeZone() async {
    final timeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZone.identifier));
  }

  Future<bool> resync(NotificationSettings settings) async {
    if (!settings.enabled) {
      return true;
    }

    try {
      await scheduleDaily(settings);
      return true;
    } on Object {
      return false;
    }
  }
}

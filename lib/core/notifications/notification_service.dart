import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:pawpal/core/router/app_router.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// One scheduled local reminder (FR-NOT-02).
class ReminderSpec {
  const ReminderSpec({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledFor,
    required this.payload,
  });

  /// Deterministic per (activity, dueAt) so reschedule/cancel is idempotent.
  final int id;
  final String title;
  final String body;
  final DateTime scheduledFor;

  /// App-internal routing data (occurrence reference); never shown.
  final String payload;
}

/// Wrapper over flutter_local_notifications (FR-NOT-01; FCM excluded per
/// FR-NOT-11). No quick actions, no snooze (FR-NOT-10); dismissing a
/// notification never changes activity status (FR-SCH-15).
class NotificationService {
  NotificationService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _channelId = 'care_reminders';

  static Future<void> init() async {
    tz_data.initializeTimeZones();
    final localZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localZone.identifier));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: darwin),
      onDidReceiveNotificationResponse: _onResponse,
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      'Care reminders',
      description: 'Reminders for pet care activities and medications',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Android 13+ (API 33) runtime permission. False when denied — scheduling
  /// still succeeds, the OS just won't display (a hint is shown in the UI).
  static Future<bool> requestPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission() ??
      true;

  /// Whether OS notifications are currently enabled for this app (no prompt).
  static Future<bool> areNotificationsEnabled() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.areNotificationsEnabled() ??
      true;

  /// Exact alarms need special access on Android 12+; when unavailable we
  /// fall back to inexact delivery (team decision, recorded for SRS §12).
  static Future<bool> canScheduleExact() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications() ??
      false;

  /// Asks for the Android 12+ exact-alarm special access so reminders
  /// deliver at the scheduled minute instead of inside the OS's
  /// (potentially long) inexact batching window. Optional by design:
  /// declining keeps the documented inexact fallback.
  static Future<bool> requestExactAlarmsPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission() ??
      false;

  static Future<void> schedule(ReminderSpec spec,
      {required bool exact}) async {
    await _plugin.zonedSchedule(
      id: spec.id,
      title: spec.title,
      body: spec.body,
      scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(
          tz.local, spec.scheduledFor.millisecondsSinceEpoch),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Care reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexact,
      payload: spec.payload,
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// Used when reminders are disabled globally (FR-NOT-03).
  static Future<void> cancelAll() => _plugin.cancelAll();

  /// Stable notification id for an occurrence (FNV-style; never zero).
  static int stableId(String key) {
    var hash = 5381;
    for (final unit in key.codeUnits) {
      hash = ((hash << 5) + hash + unit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  static void _onResponse(NotificationResponse response) {
    // FR-NOT-05/09: opens the app; status changes happen in-app only.
    final context = AppRouter.rootNavigatorKey.currentContext;
    if (context != null) AppRouter.openSchedule(context);
  }
}

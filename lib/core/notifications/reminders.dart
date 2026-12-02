import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local reminders (ADR-M06): work offline at 09:00 Dhaka on the promised
/// date; FCM is only a backup.
abstract class ReminderScheduler {
  Future<void> init();
  Future<void> schedulePromise({required int id, required String businessDate, required String title, required String body});
  Future<void> cancel(int id);

  /// A visible notification now (FR-M-090: `tracking.alert` while the app is open), on a high-importance channel.
  /// [channelId] (FR-M-091): one of [NotificationChannels]; a push shown while the app is open uses the channel
  /// Android would have used for it in the background.
  /// [payload] (FR-M-093): an app route opened when the user taps it (see [taps]).
  Future<void> showNow({required int id, required String title, required String body, required String channelName, String channelId = NotificationChannels.trackingAlerts, String? payload});

  /// Payloads of the app's own notifications the user tapped (FR-M-093).
  Stream<String> get taps;

  /// Creates (or renames) the channels, id → user-visible name (FR-M-091).
  Future<void> createChannels(Map<String, String> names);
}

/// Android notification channels (FR-M-091). A push that arrives while the app is closed is shown by Android on the
/// channel the server names (`android.notification.channel_id`), else on [general] (manifest
/// `default_notification_channel_id`), so all of them are created at sign-in with names in the app's language.
abstract final class NotificationChannels {
  static const promises = 'promises';
  static const trackingAlerts = 'tracking_alerts';
  static const general = 'general';
}

class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  bool _ready = false;

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (r) {
        final p = r.payload;
        if (p != null && p.isNotEmpty) _taps.add(p);
      },
    );
    _ready = true;
  }

  @override
  Future<void> schedulePromise({required int id, required String businessDate, required String title, required String body}) async {
    await init();
    final dhaka = tz.getLocation('Asia/Dhaka');
    final p = businessDate.split('-').map(int.parse).toList();
    final when = tz.TZDateTime(dhaka, p[0], p[1], p[2], 9);
    if (when.isBefore(tz.TZDateTime.now(dhaka))) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('promises', 'Promise reminders', importance: Importance.high, priority: Priority.high),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> showNow({required int id, required String title, required String body, required String channelName, String channelId = NotificationChannels.trackingAlerts, String? payload}) async {
    await init();
    final alarm = channelId == NotificationChannels.trackingAlerts;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: alarm ? Importance.max : Importance.high,
          priority: alarm ? Priority.max : Priority.high,
          category: alarm ? AndroidNotificationCategory.alarm : null,
        ),
      ),
    );
  }

  @override
  Future<void> createChannels(Map<String, String> names) async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final e in names.entries) {
      final alarm = e.key == NotificationChannels.trackingAlerts;
      await android.createNotificationChannel(AndroidNotificationChannel(e.key, e.value, importance: alarm ? Importance.max : Importance.high));
    }
  }
}

/// Records what would be scheduled (tests, demo).
class MemoryReminderScheduler implements ReminderScheduler {
  final scheduled = <int, String>{};
  @override
  Future<void> init() async {}
  @override
  Future<void> schedulePromise({required int id, required String businessDate, required String title, required String body}) async => scheduled[id] = businessDate;
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  /// Shown now (tests read them): id → title.
  final shown = <int, String>{};
  @override
  Future<void> showNow({required int id, required String title, required String body, required String channelName, String channelId = NotificationChannels.trackingAlerts, String? payload}) async {
    shown[id] = title;
    shownChannels[id] = channelId;
    if (payload != null) shownPayloads[id] = payload;
  }

  /// Tap route of each shown notification (tests): id → payload.
  final shownPayloads = <int, String>{};

  /// Tests tap a notification by adding its payload here.
  final tapController = StreamController<String>.broadcast();
  @override
  Stream<String> get taps => tapController.stream;

  /// Channel of each shown notification (tests): id → channel id.
  final shownChannels = <int, String>{};

  /// Channels created (tests): id → name.
  final channels = <String, String>{};
  @override
  Future<void> createChannels(Map<String, String> names) async => channels.addAll(names);
}

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalReminderScheduler());

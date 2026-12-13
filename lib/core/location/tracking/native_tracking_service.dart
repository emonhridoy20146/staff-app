import 'dart:convert';

import 'package:flutter/services.dart';

/// Bridge to the Android `LocationTrackingService` (and the battery / OEM screens) over the app's method
/// channel. Every call swallows platform errors: tracking must never crash the app, and on a platform without
/// the channel (tests, iOS later) the "probe" calls answer `null` = unknown, which the UI treats as no problem.
class NativeTrackingService {
  static const _channel = MethodChannel('com.howlader.staff/permissions');

  /// Hands the native service what it needs to upload points while the app is closed (FR-M-077): the API base
  /// URL, the points-only tracking token (contract 1.49.0, never the 15-minute access token) with its expiry,
  /// the device id, and the notification line shown when the server refuses the token ([reauthText]).
  static Future<void> storeCredentials({
    required String apiBaseUrl,
    required String trackingToken,
    required DateTime expiresAt,
    required String deviceId,
    required String reauthText,
  }) async {
    try {
      await _channel.invokeMethod('storeTrackingCredentials', {
        'apiBaseUrl': apiBaseUrl,
        'trackingToken': trackingToken,
        'expiresAtMs': expiresAt.toUtc().millisecondsSinceEpoch,
        'deviceId': deviceId,
        'reauthText': reauthText,
      });
    } catch (_) {}
  }

  /// Forgets the tracking token on the native side (duty end, logout). Buffered points stay on the phone.
  static Future<void> clearCredentials() async {
    try {
      await _channel.invokeMethod('clearTrackingCredentials');
    } catch (_) {}
  }

  /// [reason] becomes `service_started.reason` on the native side (FR-M-090): duty_start, app_open, wake, …
  /// [stopAt]: the service stops by itself at this time and is not restarted after it (reboot, wake push), also
  /// while the app is closed (FR-M-118).
  /// FR-M-132: [since] (duty start), [waiting] (items not yet synced) and [labels] (the notification's words in the
  /// app's language, see [DutyNoticeLabels]) feed the ongoing notification.
  static Future<void> start({
    required String title,
    required String text,
    String? reason,
    DateTime? stopAt,
    DateTime? since,
    int? waiting,
    Map<String, String>? labels,
  }) async {
    try {
      await _channel.invokeMethod('startNativeTracking', {
        'title': title,
        'text': text,
        'reason': ?reason,
        'stopAtMs': ?stopAt?.millisecondsSinceEpoch,
        'sinceMs': since?.millisecondsSinceEpoch ?? 0,
        'waiting': ?waiting,
        'labels': ?labels,
      });
    } catch (_) {}
  }

  /// FR-M-132: updates what the ongoing notification shows (only the values given).
  static Future<void> updateStatus({DateTime? since, int? waiting, Map<String, String>? labels}) async {
    try {
      await _channel.invokeMethod('updateTrackingStatus', {
        'sinceMs': ?since?.millisecondsSinceEpoch,
        'waiting': ?waiting,
        'labels': ?labels,
      });
    } catch (_) {}
  }

  /// FR-M-132: false when notifications (or the duty channel) are turned off, so the duty notification is hidden;
  /// null when unknown.
  static Future<bool?> probeDutyNotificationsShown() => _probe<bool>('areDutyNotificationsShown');

  /// Opens the app's notification settings.
  static Future<void> openNotificationSettings() async => _probe<bool>('openNotificationSettings');

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopNativeTracking');
    } catch (_) {}
  }

  static Future<bool> isRunning() async => await probeRunning() ?? false;

  /// Whether the native service runs; null when unknown (no channel).
  static Future<bool?> probeRunning() => _probe<bool>('isNativeTrackingRunning');

  /// True when the server refused the tracking token (401/403) or it ran out; null when unknown.
  static Future<bool?> probeAuthFailed() => _probe<bool>('isTrackingAuthFailed');

  /// True while Android may stop the app to save battery; null when unknown.
  static Future<bool?> probeBatteryOptimised() => _probe<bool>('isBatteryOptimised');

  /// `Build.MANUFACTURER` (e.g. "Xiaomi"); null when unknown.
  static Future<String?> manufacturer() => _probe<String>('manufacturer');

  /// Shows Android's "ignore battery optimisations" dialog; answers granted / denied, null when unknown.
  static Future<String?> requestIgnoreBatteryOptimisations() => _probe<String>('requestBatteryOptimisation');

  /// Opens the brand's autostart / background screen (Xiaomi, Oppo, Vivo, Realme, Samsung, …) or the closest
  /// stock screen; false when none could be opened.
  static Future<bool> openBackgroundSettings() async => await _probe<bool>('openBatterySettings') ?? false;

  static Future<T?> _probe<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } catch (_) {
      return null;
    }
  }

  /// FR-M-090: the phone's location state now (`permission` always | while_in_use | denied, `gpsOn`,
  /// `batteryOptimized`); null when unknown (no channel).
  static Future<Map<String, dynamic>?> locationState() async {
    try {
      final m = await _channel.invokeMethod<Map<Object?, Object?>>('locationState');
      return m?.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  /// FR-M-090: shows Google Play services' one-tap "turn on location" dialog (the location settings screen when the
  /// phone has no Play services). True when location is on afterwards; null when unknown (no channel).
  static Future<bool?> requestGpsEnable() => _probe<bool>('requestGpsEnable');

  /// FR-M-090: location state events the native service queued and has not sent yet (contract 1.58.0
  /// `LocationStateEvent`); they are removed from the native queue.
  static Future<List<Map<String, dynamic>>> readBufferedStates() async {
    try {
      final json = await _channel.invokeMethod<String>('readBufferedStates');
      if (json == null || json == '[]') return [];
      return (jsonDecode(json) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> readBufferedPoints() async {
    try {
      final json = await _channel.invokeMethod<String>('readBufferedPoints');
      if (json == null || json == '[]') return [];
      final list = jsonDecode(json) as List;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }
}

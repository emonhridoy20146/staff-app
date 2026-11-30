import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../../../core/notifications/reminders.dart';
import '../../../core/providers.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import 'location_tracker.dart';

/// Tracking pushes from field-api's watchdog (contract 1.58.0 §3.9s, FR-LOC-017, FR-M-090).
///
/// * `{ type: tracking.wake, incidentId, kind }` — data-only, at most every 10 minutes while an incident is open:
///   the app restarts its location service and reports its state. Shows nothing. Acted on only while on duty
///   (the tracker ignores it otherwise, CLAUDE.md §2.6).
/// * `{ type: tracking.alert, incidentId, kind }` — visible, once per incident ("GPS চালু করুন" / "অ্যাপ খুলুন").
///   Android shows it itself while the app is in the background; in front the app shows it ([alert]).
///
/// Wakes closer together than [minGap] are folded into the first (a retried push must not restart twice).
class TrackingPushHandler {
  TrackingPushHandler({required Clock clock, required Future<void> Function(String? kind) wake, required Future<void> Function(String? kind) alert, this.minGap = const Duration(minutes: 1)})
      : _clock = clock,
        _wake = wake,
        _alert = alert;

  static const wakeType = 'tracking.wake';
  static const alertType = 'tracking.alert';

  final Clock _clock;
  final Future<void> Function(String? kind) _wake;
  final Future<void> Function(String? kind) _alert;
  final Duration minGap;
  DateTime? _lastWake;

  /// Handles one message's data; false for any other type.
  bool handle(Map<String, dynamic> data) {
    final kind = data['kind'] as String?;
    switch (data['type']) {
      case wakeType:
        final now = _clock.nowUtc();
        final last = _lastWake;
        if (last != null && now.difference(last) < minGap) return true;
        _lastWake = now;
        unawaited(_wake(kind).catchError((Object _) {}));
        return true;
      case alertType:
        unawaited(_alert(kind).catchError((Object _) {}));
        return true;
      default:
        return false;
    }
  }
}

/// Notification id of the in-app `tracking.alert` (one at a time; a new one replaces it).
const trackingAlertNotificationId = 7703;

/// The alert's words by incident kind: `gps_off` asks to turn GPS on, anything else (`tracking_lost`, unknown) to
/// open the app.
({String title, String body}) trackingAlertText(AppLocalizations l, String? kind) => kind == 'gps_off'
    ? (title: l.trackingAlertGpsOffTitle, body: l.trackingAlertGpsOffBody)
    : (title: l.trackingAlertLostTitle, body: l.trackingAlertLostBody);

final trackingPushHandlerProvider = Provider<TrackingPushHandler>((ref) => TrackingPushHandler(
      clock: ref.watch(clockProvider),
      wake: (kind) => ref.read(locationTrackerProvider).onWake(kind),
      alert: (kind) async {
        final l = lookupAppLocalizations(Locale(ref.read(languageCodeProvider)));
        final text = trackingAlertText(l, kind);
        await ref.read(reminderSchedulerProvider).showNow(id: trackingAlertNotificationId, title: text.title, body: text.body, channelName: l.trackingAlertChannel);
      },
    ));

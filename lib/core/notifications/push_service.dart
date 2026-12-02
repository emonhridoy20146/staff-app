import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../../l10n/app_localizations.dart';
import '../api/field_api.dart';
import '../providers.dart';
import 'push_router.dart';
import 'reminders.dart';

/// One push message as the app sees it (FR-M-091): the FCM `data` map and, for a visible message, the title and
/// body Android shows (null for a data-only message such as `sync` or `tracking.wake`).
class PushMessage {
  const PushMessage({required this.data, this.title, this.body, this.channelId, this.forwarded = false, this.opened = false});
  final Map<String, dynamic> data;
  final String? title;
  final String? body;

  /// `android.notification.channel_id` the server set, if any.
  final String? channelId;

  /// Arrived while the app was in the background and was forwarded from the background isolate: Android has
  /// already shown its notification, so the app only acts on the data.
  final bool forwarded;

  /// FR-M-093: the user tapped this message's notification (FCM `onMessageOpenedApp` / `getInitialMessage`): the
  /// app only opens its route; the data was already handled when it arrived (or the next pull brings it).
  final bool opened;

  String? get type => data['type'] as String?;
}

/// The push transport (FCM in the APK, owner decision D-1, ADR-M52). Tests and the demo use [NoPushTransport].
abstract class PushTransport {
  /// False when Firebase is not set up in this build (no `google-services.json`): the app works without push.
  bool get available;

  /// This phone's FCM token, or null when there is none (no Play services, no network yet).
  Future<String?> token();
  Stream<String> get tokenRefresh;

  /// Messages received while the app process runs: in front (FCM `onMessage`) and, forwarded by the background
  /// handler, while it is in the background.
  Stream<PushMessage> get messages;

  /// Sign-out: the token stops working, so field-api drops it at its next send (it has no "remove" route).
  Future<void> deleteToken();
}

class NoPushTransport implements PushTransport {
  const NoPushTransport();
  @override
  bool get available => false;
  @override
  Future<String?> token() async => null;
  @override
  Stream<String> get tokenRefresh => const Stream.empty();
  @override
  Stream<PushMessage> get messages => const Stream.empty();
  @override
  Future<void> deleteToken() async {}
}

/// The channel a visible push is shown on while the app is open: the server's choice, else by message type.
String channelForPush(PushMessage m) {
  const known = {NotificationChannels.promises, NotificationChannels.trackingAlerts, NotificationChannels.general};
  if (m.channelId != null && known.contains(m.channelId)) return m.channelId!;
  final t = m.type ?? '';
  if (t.startsWith('tracking.')) return NotificationChannels.trackingAlerts;
  if (t.startsWith('promise')) return NotificationChannels.promises;
  return NotificationChannels.general;
}

/// FR-M-091: FCM token registration and message handling while signed in.
///
/// * [start] at sign-in (and app open signed in): creates the notification channels, registers the token with
///   `POST /devices/push-token {deviceId, fcmToken}` and again whenever FCM rotates it; listens for messages.
/// * Each message's data goes to [PushRouter] (`sync` → [PushSyncTrigger], `tracking.*` → the location feature).
///   A visible message nobody owns is shown on its channel while the app is in front (Android shows it itself in
///   the background).
/// * Registration is an online-only action (ADR-M08): a failed one is retried by [retry] (app resume, network back).
/// * [stop] at sign-out: stops listening and deletes the token.
class PushService {
  PushService({
    required PushTransport transport,
    required FieldApi Function() api,
    required String deviceId,
    required PushRouter router,
    required ReminderScheduler notifications,
    required Map<String, String> Function() channelNames,
    void Function(String route)? open,
  })  : _transport = transport,
        _api = api,
        _deviceId = deviceId,
        _router = router,
        _notifications = notifications,
        _channelNames = channelNames,
        _open = open ?? ((_) {});

  final PushTransport _transport;
  final FieldApi Function() _api;
  final String _deviceId;
  final PushRouter _router;
  final ReminderScheduler _notifications;
  final Map<String, String> Function() _channelNames;
  final void Function(String route) _open;

  StreamSubscription<String>? _refresh;
  StreamSubscription<String>? _taps;
  StreamSubscription<PushMessage>? _messages;
  String? _registered;
  String? _pending;
  int _nextId = 7800;

  bool get started => _messages != null;

  /// The token field-api has (tests, diagnostics).
  String? get registeredToken => _registered;

  Future<void> start() async {
    if (!_transport.available || started) return;
    _messages = _transport.messages.listen(handle);
    // FR-M-093: a tap on a notification the app showed itself opens its route.
    _taps = _notifications.taps.listen(_open);
    _refresh = _transport.tokenRefresh.listen((t) => unawaited(_register(t)));
    try {
      await _notifications.createChannels(_channelNames());
    } catch (_) {}
    String? t;
    try {
      t = await _transport.token();
    } catch (_) {}
    if (t != null) await _register(t);
  }

  /// Registers a token that failed before (no network, server error).
  Future<void> retry() async {
    final t = _pending;
    if (t != null && started) await _register(t);
  }

  Future<void> _register(String token) async {
    if (token == _registered) return;
    _pending = token;
    try {
      await _api().registerPushToken(deviceId: _deviceId, fcmToken: token);
      _registered = token;
      if (_pending == token) _pending = null;
    } catch (_) {
      // Kept in _pending for retry(); push is a backup channel, nothing to show.
    }
  }

  /// One message (also called by tests).
  Future<void> handle(PushMessage m) async {
    final route = _router.openRouteFor(m.data);
    if (m.opened) {
      if (route != null) _open(route);
      return;
    }
    // A message with a route to open is still shown in front (its feature only acts on the data).
    if (_router.route(m.data) && route == null) return;
    if (m.forwarded || m.title == null) return;
    final l = _channelNames();
    final channel = channelForPush(m);
    try {
      await _notifications.showNow(id: _nextId++, title: m.title!, body: m.body ?? '', channelId: channel, channelName: l[channel] ?? channel, payload: route);
    } catch (_) {}
  }

  /// [deleteToken] false only when the app itself shuts down (the phone stays signed in).
  Future<void> stop({bool deleteToken = true}) async {
    await _messages?.cancel();
    await _refresh?.cancel();
    await _taps?.cancel();
    _taps = null;
    _messages = null;
    _refresh = null;
    _registered = null;
    _pending = null;
    if (!deleteToken || !_transport.available) return;
    try {
      await _transport.deleteToken();
    } catch (_) {}
  }
}

/// Overridden at start-up with the FCM transport when Firebase is set up (main.dart).
final pushTransportProvider = Provider<PushTransport>((ref) => const NoPushTransport());

/// Channel names in the app's language, id → name.
final pushChannelNamesProvider = Provider<Map<String, String> Function()>((ref) => () {
      final l = lookupAppLocalizations(Locale(ref.read(languageCodeProvider)));
      return {
        NotificationChannels.promises: l.pushChannelPromises,
        NotificationChannels.trackingAlerts: l.trackingAlertChannel,
        NotificationChannels.general: l.pushChannelGeneral,
      };
    });

final pushServiceProvider = Provider<PushService>((ref) {
  final s = PushService(
    transport: ref.watch(pushTransportProvider),
    api: () => ref.read(fieldApiProvider),
    deviceId: ref.watch(deviceIdentityProvider).deviceId,
    router: ref.watch(pushRouterProvider),
    notifications: ref.watch(reminderSchedulerProvider),
    channelNames: ref.watch(pushChannelNamesProvider),
    open: (route) => ref.read(pushOpenRequestsProvider).add(route),
  );
  ref.onDispose(() => unawaited(s.stop(deleteToken: false)));
  return s;
});

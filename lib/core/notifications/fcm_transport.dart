import 'dart:async';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_service.dart';

/// FCM transport (FR-M-091, owner decision D-1, ADR-M52).
///
/// Firebase is configured only by `android/app/google-services.json`, which is never committed: CI writes it from
/// the `GOOGLE_SERVICES_JSON` secret before the APK build. A build without it (local debug, tests) still runs:
/// [initFirebasePush] answers false and the app uses [NoPushTransport].

/// Name under which the running app's isolate listens for messages the background handler forwards.
const pushPortName = 'howlader_push';

/// Sets Firebase up; false when this build has no Firebase configuration (or no Play services). Never throws.
Future<bool> initFirebasePush() async {
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
    return true;
  } catch (_) {
    return false;
  }
}

/// Background handler (FCM runs it in its own isolate while the app is not in front or not running).
///
/// * App process alive (in the background, signed in): the data goes to the app's isolate ([forwardToApp]),
///   which handles it as in front (`sync` pulls, `tracking.wake` restarts and reports).
/// * App not running: nothing to do here. `tracking.wake` is handled natively by `TrackingWakeReceiver` (it can
///   start the location service, and this isolate has no database or session); a `sync` nudge is covered by the
///   pull at the next app open; a visible message is already shown by Android on its channel.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  forwardToApp(message.data);
}

/// Sends [data] to the app's isolate if one listens; false when the app is not running.
bool forwardToApp(Map<String, dynamic> data, {SendPort? Function(String name)? lookup}) {
  final port = (lookup ?? IsolateNameServer.lookupPortByName)(pushPortName);
  if (port == null) return false;
  port.send(Map<String, Object?>.from(data));
  return true;
}

class FcmPushTransport implements PushTransport {
  FcmPushTransport() {
    _port = ReceivePort();
    IsolateNameServer.removePortNameMapping(pushPortName);
    IsolateNameServer.registerPortWithName(_port.sendPort, pushPortName);
    _port.listen((m) {
      if (m is Map) _forwarded.add(PushMessage(data: Map<String, dynamic>.from(m), forwarded: true));
    });
  }

  late final ReceivePort _port;
  final _forwarded = StreamController<PushMessage>.broadcast();

  FirebaseMessaging get _fm => FirebaseMessaging.instance;

  // ADR-M52: field-api sends with the FCM HTTP v1 `message.token` (a registration token), so the app keeps
  // getToken / onTokenRefresh / deleteToken. firebase_messaging 17 deprecates them for register() / onRegistered,
  // which give a Firebase Installation ID for direct send; switch when field-api sends that way.

  @override
  bool get available => true;

  @override
  // ignore: deprecated_member_use
  Future<String?> token() => _fm.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefresh => _fm.onTokenRefresh;

  @override
  Stream<PushMessage> get messages {
    final front = FirebaseMessaging.onMessage.map((m) => PushMessage(
          data: m.data,
          title: m.notification?.title,
          body: m.notification?.body,
          channelId: m.notification?.android?.channelId,
        ));
    // FR-M-093: a notification tapped while the app was in the background, or that started it.
    PushMessage opened(RemoteMessage m) => PushMessage(data: m.data, opened: true);
    final tapped = FirebaseMessaging.onMessageOpenedApp.map(opened);
    final launched = Stream.fromFuture(_fm.getInitialMessage()).where((m) => m != null).map((m) => opened(m!));
    return StreamGroupLite.merge([front, _forwarded.stream, tapped, launched]);
  }

  @override
  // ignore: deprecated_member_use
  Future<void> deleteToken() => _fm.deleteToken();
}

/// Merges broadcast streams without a package dependency.
abstract final class StreamGroupLite {
  static Stream<T> merge<T>(List<Stream<T>> streams) {
    late final StreamController<T> c;
    final subs = <StreamSubscription<T>>[];
    c = StreamController<T>(
      onListen: () {
        for (final s in streams) {
          subs.add(s.listen(c.add, onError: c.addError));
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
        subs.clear();
      },
    );
    return c.stream;
  }
}

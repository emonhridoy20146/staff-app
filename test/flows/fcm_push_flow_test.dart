import 'dart:async';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/notifications/fcm_transport.dart';
import 'package:staff_app/core/notifications/push_service.dart';
import 'package:staff_app/core/notifications/reminders.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/auth/auth.dart';
import 'package:staff_app/features/location/location.dart';

import 'helpers.dart';

/// A push transport the test drives (no Firebase in unit tests).
class FakePushTransport implements PushTransport {
  FakePushTransport({this.currentToken = 'fcm-token-000000000001'});
  String? currentToken;
  final refresh = StreamController<String>.broadcast();
  final incoming = StreamController<PushMessage>.broadcast();
  int deletes = 0;

  @override
  bool get available => true;
  @override
  Future<String?> token() async => currentToken;
  @override
  Stream<String> get tokenRefresh => refresh.stream;
  @override
  Stream<PushMessage> get messages => incoming.stream;
  @override
  Future<void> deleteToken() async {
    deletes++;
    currentToken = null;
  }
}

/// Lets the fake API's async round trips finish.
Future<void> idle() => Future<void>.delayed(const Duration(milliseconds: 20));

/// FR-M-091 (owner decision D-1, ADR-M52): the FCM transport — token registration, message routing, the
/// no-Firebase fallback and the background isolate's forwarding.
void main() {
  const channel = MethodChannel('com.howlader.staff/permissions');

  group('channel of a visible push', () {
    test('server channel wins when known; else by type; else general', () {
      expect(channelForPush(const PushMessage(data: {'type': 'x'}, channelId: 'promises')), NotificationChannels.promises);
      expect(channelForPush(const PushMessage(data: {'type': 'promise.due'}, channelId: 'nope')), NotificationChannels.promises);
      expect(channelForPush(const PushMessage(data: {'type': 'tracking.alert'})), NotificationChannels.trackingAlerts);
      expect(channelForPush(const PushMessage(data: {'type': 'notice.new'})), NotificationChannels.general);
      expect(channelForPush(const PushMessage(data: {})), NotificationChannels.general);
    });
  });

  group('background handler', () {
    test('forwards the data to the running app; false when the app is not running', () async {
      expect(forwardToApp({'type': 'sync'}, lookup: (_) => null), isFalse);
      final port = ReceivePort();
      addTearDown(port.close);
      String? looked;
      final sent = forwardToApp({'type': 'tracking.wake', 'kind': 'gps_off'}, lookup: (n) {
        looked = n;
        return port.sendPort;
      });
      expect(sent, isTrue);
      expect(looked, pushPortName);
      expect(await port.first, {'type': 'tracking.wake', 'kind': 'gps_off'});
    });
  });

  group('on the phone', () {
    late Harness h;
    late FakePushTransport transport;
    late List<MethodCall> calls;

    setUp(() {
      transport = FakePushTransport();
      h = Harness(extra: [pushTransportProvider.overrideWithValue(transport)]);
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c);
        return switch (c.method) {
          'readBufferedStates' || 'readBufferedPoints' => '[]',
          'locationState' => {'permission': 'always', 'gpsOn': true, 'batteryOptimized': false},
          'isTrackingAuthFailed' => false,
          _ => true,
        };
      });
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      await h.dispose();
    });

    PushService push() => h.read(pushServiceProvider);

    test('sign-in registers the token with this device; a rotated token is registered again', () async {
      await h.signIn();
      await push().start();
      expect(h.api.pushTokens, [
        {'deviceId': h.read(deviceIdentityProvider).deviceId, 'fcmToken': 'fcm-token-000000000001'},
      ]);
      // Channels exist before any push arrives, named in the app's language (bn after signIn).
      expect(h.reminders.channels[NotificationChannels.general], 'বার্তা ও নোটিশ');
      expect(h.reminders.channels.keys, containsAll([NotificationChannels.promises, NotificationChannels.trackingAlerts]));

      await push().start(); // already started: nothing again
      transport.refresh.add('fcm-token-000000000002');
      await idle();
      expect(h.api.pushTokens.map((b) => b['fcmToken']), ['fcm-token-000000000001', 'fcm-token-000000000002']);
      expect(push().registeredToken, 'fcm-token-000000000002');
    });

    test('a failed registration is retried (app resume / network back)', () async {
      await h.signIn();
      h.api.pushTokenFails = true;
      await push().start();
      expect(h.api.pushTokens, isEmpty);
      expect(push().registeredToken, isNull);
      h.api.pushTokenFails = false;
      await push().retry();
      expect(h.api.pushTokens, hasLength(1));
      await push().retry(); // nothing pending
      expect(h.api.pushTokens, hasLength(1));
    });

    test('sync push pulls and shows nothing; tracking.alert is shown by the location feature', () async {
      await h.signIn();
      await push().start();
      final pulls = h.api.pullQueries.length;
      transport.incoming.add(const PushMessage(data: {'type': 'sync', 'reason': 'erp', 'customerId': 'c1'}));
      await idle();
      await h.read(syncEngineProvider).syncNow();
      expect(h.api.pullQueries.length, greaterThan(pulls));
      expect(h.reminders.shown, isEmpty);

      transport.incoming.add(const PushMessage(data: {'type': 'tracking.alert', 'incidentId': 'i1', 'kind': 'gps_off'}, title: 'GPS off', body: '…'));
      await idle();
      expect(h.reminders.shown.keys, [trackingAlertNotificationId]);
      expect(h.reminders.shown[trackingAlertNotificationId], isNot('GPS off')); // the app's own words, not twice
    });

    test('visible pushes nobody owns are shown in front on their channel; forwarded ones are not shown again', () async {
      await h.signIn();
      await push().start();
      transport.incoming.add(const PushMessage(data: {'type': 'promise.due', 'customerId': 'c1'}, title: 'Promise today', body: 'Rahim'));
      transport.incoming.add(const PushMessage(data: {'type': 'notice.new'}, title: 'New notice', body: 'Read it'));
      transport.incoming.add(const PushMessage(data: {'type': 'notice.new'}, title: 'Seen in background', forwarded: true));
      transport.incoming.add(const PushMessage(data: {'type': 'unknown.data'}));
      await idle();
      expect(h.reminders.shown.values, ['Promise today', 'New notice']);
      expect(h.reminders.shownChannels.values, [NotificationChannels.promises, NotificationChannels.general]);
    });

    test('logout stops listening and deletes the token', () async {
      await h.signIn();
      await push().start();
      await h.read(sessionProvider.notifier).logout();
      expect(transport.deletes, 1);
      expect(push().started, isFalse);
      transport.incoming.add(const PushMessage(data: {'type': 'notice.new'}, title: 'After logout'));
      await idle();
      expect(h.reminders.shown, isEmpty);
    });
  });

  group('without Firebase (debug build, tests)', () {
    test('the default transport does nothing and registers nothing', () async {
      final h = Harness();
      addTearDown(h.dispose);
      await h.signIn();
      final p = h.read(pushServiceProvider);
      await p.start();
      expect(p.started, isFalse);
      expect(h.api.pushTokens, isEmpty);
      await p.stop();
    });
  });
}

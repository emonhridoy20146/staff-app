import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/visits/src/visits.dart' show visitMayTakeFix;

import 'helpers.dart';

/// FR-M-108 (contract 1.81.0, field-api FR-VIS-007): every visit says where it was recorded; the office
/// sees the distance from the customer's pin and a small map; off duty no location is taken.
void main() {
  group('rules', () {
    test('a visit row reads the point, the pin, the fix time and the distance', () {
      final v = AdminVisit.fromJson({
        'id': 'v1',
        'customerId': 'c1',
        'userId': 'u1',
        'checkInAt': '2026-11-15T04:00:00Z',
        'outcome': 'not_home',
        'geo': {'lat': 22.71, 'lng': 90.36, 'accuracyM': 12, 'mock': false, 'fixAt': '2026-11-15T03:59:30Z'},
        'customerPin': {'lat': 22.709, 'lng': 90.36},
        'distanceToPinM': 111,
        'flags': <String>[],
        'customer': {
          'id': 'c1',
          'name': {'bn': 'করিম', 'en': 'Karim'},
          'code': 'C-1',
        },
        'user': {'id': 'u1', 'name': 'Rakib'},
      }, 'bn');
      expect((v.customerName, v.userName, v.hasPoint, v.hasPin, v.distanceM, v.fixAt), ('করিম', 'Rakib', true, true, 111, DateTime.utc(2026, 11, 15, 3, 59, 30)));
      expect(v.kind(), VisitPlaceKind.near);
      expect(v.kind(farM: 100), VisitPlaceKind.far);
    });

    test('the verdict, worst first; the distance is worked out only when an older server sent none', () {
      AdminVisit row(Map<String, dynamic> j) => AdminVisit.fromJson({'id': 'v', 'customerId': 'c', 'userId': 'u', 'outcome': 'other', ...j}, 'en');
      const geo = {'lat': 22.71, 'lng': 90.36, 'accuracyM': 8};
      expect(
        row({
          'geo': {...geo, 'mock': true},
          'distanceToPinM': 5,
        }).kind(),
        VisitPlaceKind.mock,
      );
      expect(row({'geo': null, 'geoUnavailableReason': 'off_duty'}).kind(), VisitPlaceKind.offDuty);
      expect(
        row({
          'geo': null,
          'flags': ['off_duty'],
        }).kind(),
        VisitPlaceKind.offDuty,
      );
      expect(row({'geo': null, 'geoUnavailableReason': 'timeout'}).kind(), VisitPlaceKind.none);
      expect(
        row({
          'geo': geo,
          'distanceToPinM': 40,
          'flags': ['far_from_pin'],
        }).kind(),
        VisitPlaceKind.far,
      );
      final old = row({
        'geo': geo,
        'customerPin': {'lat': 22.711, 'lng': 90.36},
      });
      expect(old.distanceM, inInclusiveRange(105, 115));
      expect(row({'geo': geo}).distanceM, isNull);
    });

    test('a visit takes a fix only on duty; a break only when tracking runs in breaks; no duty hours: always', () {
      bool may(String? s, {bool applies = true, bool breaks = false}) => visitMayTakeFix(attendanceApplies: applies, dayStatus: s, trackDuringBreak: breaks);
      expect(may('onDuty'), isTrue);
      expect(may('notStarted'), isFalse);
      expect(may('offDuty'), isFalse);
      expect(may(null), isFalse);
      expect(may('onBreak'), isFalse);
      expect(may('onBreak', breaks: true), isTrue);
      expect(may(null, applies: false), isTrue);
    });
  });

  group('recording', () {
    late Harness h;
    setUp(() => h = Harness());

    Future<Map<String, dynamic>> lastVisitPayload() async {
      final db = h.read(databaseProvider);
      final rows = await (db.select(db.outbox)..where((t) => t.entity.equals('visit'))).get();
      return jsonDecode(rows.last.payloadJson) as Map<String, dynamic>;
    }

    testWidgets('off duty: no fix is taken, the visit is saved with off_duty; on duty: the fix with its time', (t) async {
      await t.runAsync(h.signIn);
      t.view.physicalSize = const Size(412, 1800) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      Future<void> settle() async {
        for (var i = 0; i < 12; i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 100));
        }
      }

      final db = h.read(databaseProvider);
      final customer = (await t.runAsync(() => db.select(db.customers).get()))!.first;
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      await settle();

      Future<void> saveVisit() async {
        unawaited(h.read(routerProvider).push('/visit/${customer.serverId}'));
        await settle();
        await t.tap(find.byType(ChoiceChip).at(3)); // not home
        await t.pump();
        await t.tap(find.byType(FilledButton).last);
        await settle();
        // FR-M-043: far from the pin asks once; record anyway.
        final far = find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton));
        if (far.evaluate().isNotEmpty) {
          await t.tap(far);
          await settle();
        }
      }

      await saveVisit();
      expect(find.byKey(const Key('action-location-dialog')), findsNothing, reason: 'never held back for want of a location off duty');
      final off = await t.runAsync(lastVisitPayload);
      expect(off!['geo'], isNull);
      expect(off['geoUnavailableReason'], 'off_duty');

      await t.runAsync(() async => h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg()));
      await settle();
      await saveVisit();
      final on = await t.runAsync(lastVisitPayload);
      expect((on!['geo'] as Map)['lat'], isNotNull);
      expect((on['geo'] as Map)['fixAt'], isNotNull);
      expect(on.containsKey('geoUnavailableReason'), isFalse);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    });
  });

  group('admin', () {
    Future<void> settle(WidgetTester t, {int rounds = 12}) async {
      for (var i = 0; i < rounds; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Harness> open(WidgetTester t, String route, {void Function(Harness h)? before}) async {
      final h = Harness(extra: [adminKeepAliveProvider.overrideWithValue(const Duration(milliseconds: 300))]);
      h.api.admin.enabled = true;
      before?.call(h);
      await t.runAsync(h.signIn);
      t.view.physicalSize = const Size(412, 1800) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      await settle(t);
      h.read(routerProvider).go(route);
      await settle(t);
      return h;
    }

    Future<void> close(WidgetTester t, Harness h) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(milliseconds: 400));
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    }

    testWidgets('the day list says where each visit was recorded', (t) async {
      final h = await open(t, '/admin/visits');
      expect(find.byKey(const Key('admin-visit-vi-1')), findsOneWidget);
      expect(find.textContaining('দূরত্ব 14 মি'), findsOneWidget);
      expect(find.textContaining('দূরত্ব 420 মি'), findsOneWidget);
      expect(find.textContaining('ডিউটির বাইরে, লোকেশন রাখা হয়নি'), findsOneWidget);
      expect(find.byIcon(Icons.wrong_location_rounded), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('a visit opens the map of the point and the pin, then the route of that day', (t) async {
      final h = await open(t, '/admin/visits');
      await t.tap(find.byKey(const Key('admin-visit-vi-2')));
      await settle(t, rounds: 4);
      expect(find.byKey(const Key('admin-visit-map')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('admin-visit-map')), matching: find.byKey(const Key('map-attribution'))), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const Key('admin-visit-place'))).data, 'দূরত্ব 420 মি');
      expect(find.textContaining('নির্ভুলতা 18 মি'), findsOneWidget);
      await t.tap(find.byKey(const Key('admin-visit-route')));
      await settle(t);
      final uri = h.read(routerProvider).state.uri;
      expect(uri.path, '/admin/live/u-fs-022/route');
      expect(uri.queryParameters['date'], h.clock.businessDate());
      await close(t, h);
    });

    testWidgets('off duty: no map point, the pin only and the reason; one staff member only', (t) async {
      final h = await open(t, '/admin/visits?userId=u-fs-022&name=Mitu');
      expect(find.byKey(const Key('admin-visit-vi-1')), findsNothing);
      await t.tap(find.byKey(const Key('admin-visit-vi-3')));
      await settle(t, rounds: 4);
      expect(find.byKey(const Key('admin-visit-map')), findsOneWidget, reason: 'the customer pin is still shown');
      expect(t.widget<Text>(find.byKey(const Key('admin-visit-place'))).data, 'ডিউটির বাইরে, লোকেশন রাখা হয়নি');
      await close(t, h);
    });

    testWidgets('English, dark, font scale 1.3 on a 360 dp phone: list and sheet fit', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await open(t, '/admin/visits', before: (h) {});
      await t.runAsync(() => h.read(uiPrefsProvider.notifier).update(const UiPrefs(language: 'en', themeMode: ThemeMode.dark)));
      t.view.physicalSize = const Size(360, 1600) * 2;
      await settle(t);
      expect(find.textContaining('420 m from the pin'), findsOneWidget);
      expect(find.textContaining('Off duty, location not kept'), findsOneWidget);
      await t.tap(find.byKey(const Key('admin-visit-vi-1')));
      await settle(t, rounds: 4);
      expect(t.widget<Text>(find.byKey(const Key('admin-visit-place'))).data, '14 m from the pin');
      expect(find.text('Open on the route map'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('without visit.view: no access, no call', (t) async {
      final h = await open(t, '/admin/visits', before: (h) => h.api.admin.denied.add('visit.view'));
      expect(find.byKey(const Key('admin-visit-vi-1')), findsNothing);
      await close(t, h);
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/location/fix_quality.dart';
import 'package:staff_app/core/location/location_engine.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/ui/hold_to_confirm.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/visits/src/visits.dart' show VisitPullHandler;
import 'package:staff_app/l10n/app_localizations_bn.dart';

import 'helpers.dart';

/// FR-M-143 (plan B): fixes are graded and shown with their ±m wherever they are used; a poor, unknown or missing fix
/// never blocks a save (owner rule); off duty the lists read no location and say so; the server's pinCheck is kept.
void main() {
  final l = AppLocalizationsBn();

  Future<void> settle(WidgetTester t, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// Reads the database from the test: a save still running in fake time holds the database, so a read that does
  /// not answer within a real second is tried again after pumping (a plain `runAsync` read could wait for ever).
  Future<T> dbRead<T>(WidgetTester t, Future<T> Function() read) async {
    for (var i = 0; i < 50; i++) {
      // runAsync reports an error thrown inside it, so the timeout is caught in there.
      final r = await t.runAsync(() async {
        try {
          return (value: await read().timeout(const Duration(seconds: 1)));
        } on TimeoutException {
          return null;
        }
      });
      if (r != null) return r.value;
      await t.pump(const Duration(milliseconds: 200));
    }
    throw StateError('database did not answer');
  }

  Future<Harness> start(WidgetTester t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 1800) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  Future<CustomerRow> pinned(WidgetTester t, Harness h) async {
    final db = h.read(databaseProvider);
    return (await dbRead(t, () => (db.select(db.customers)..where((c) => c.lat.isNotNull() & c.lng.isNotNull())).get())).first;
  }

  /// The phone's fix from now on: at the customer's pin, with [acc] metres of accuracy.
  void fixAt(Harness h, CustomerRow c, double acc) =>
      (h.read(locationEngineProvider) as FakeLocationEngine).fix = GeoFix(lat: c.lat!, lng: c.lng!, accuracyM: acc, fixAt: testNow);

  Future<void> workIn(WidgetTester t, Harness h) async {
    await t.runAsync(() async => h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg()));
    await settle(t, 4);
  }

  String bannerText(WidgetTester t, Key key) =>
      t.widgetList<Text>(find.descendant(of: find.byKey(key), matching: find.byType(Text))).map((w) => w.data ?? '').join(' ');

  /// Amount 500 → method → review.
  Future<void> toReview(WidgetTester t, Harness h, CustomerRow c) async {
    unawaited(h.read(routerProvider).push('/collect/${c.serverId}'));
    await settle(t);
    for (final k in ['5', '0', '0']) {
      await t.tap(find.text(k).last);
      await t.pump();
    }
    await t.tap(find.widgetWithText(FilledButton, l.actionContinue).last);
    await settle(t, 4);
    await t.tap(find.widgetWithText(FilledButton, l.actionContinue).last);
    await settle(t, 6);
  }

  group('collect', () {
    for (final (acc, grade) in [(90.0, FixGrade.weak), (1500.0, FixGrade.poor), (unknownAccuracyM, FixGrade.unknown), (12.0, FixGrade.good)]) {
      testWidgets('the review says a ${grade.name} fix in words with its ±m (no green "accurate" for every fix)', (t) async {
        final h = await start(t);
        final c = await pinned(t, h);
        fixAt(h, c, acc);
        await toReview(t, h, c);
        final f = h.read(fmtProvider);
        final key = Key('fix-banner-${grade.name}');
        expect(find.byKey(key), findsOneWidget);
        final text = bannerText(t, key);
        switch (grade) {
          case FixGrade.good:
            expect(text, contains(l.fixGood(f.distance(12))));
            expect(text, contains(l.pinCheckNear));
            expect(text, isNot(contains(l.fixStillSaves)));
          case FixGrade.weak:
            expect(text, contains(l.fixWeak(f.distance(90))));
            expect(text, contains(l.pinCheckNear), reason: '0 m + 90 m is inside 150 m');
          case FixGrade.poor:
            expect(text, contains(l.fixPoor(f.distance(1500))));
            expect(text, contains(l.pinUncertainNear(f.distance(0))), reason: '±1.5 km cannot say "at the pin"');
            expect(text, contains(l.fixStillSaves));
          case FixGrade.unknown:
            expect(text, contains(l.fixAccuracyUnknown));
            expect(text, isNot(contains(f.distance(1000))), reason: 'the marker is never shown as ±1 000 m');
            expect(text, isNot(contains('±')));
            expect(text, contains(l.fixStillSaves));
        }
        expect(find.text(l.collectGpsAccurate(f.num(acc.round()))), findsNothing);
        await close(t, h);
      });
    }

    testWidgets('a poor fix never holds the collection back: confirming saves it with the fix as it is', (t) async {
      final h = await start(t);
      final c = await pinned(t, h);
      fixAt(h, c, 1500);
      await toReview(t, h, c);
      // The hold-to-confirm button's own confirm (the hold itself is the button's concern, tested with it).
      t.widget<HoldToConfirmButton>(find.byType(HoldToConfirmButton)).onConfirmed();
      await settle(t);
      expect(find.byKey(const Key('action-location-dialog')), findsNothing);
      expect(find.byType(AlertDialog), findsNothing, reason: 'no new question for a rough fix');
      final db = h.read(databaseProvider);
      final rows = await dbRead(t, () => db.select(db.collections).get());
      expect(rows, hasLength(1));
      expect([rows.single.customerId, rows.single.amountPoisha, rows.single.accuracyM], [c.serverId, 50000, 1500.0]);
      final out = await dbRead(t, () => (db.select(db.outbox)..where((o) => o.entity.equals('collection'))).get());
      final geo = (jsonDecode(out.single.payloadJson) as Map)['geo'] as Map;
      expect([geo['accuracyM'], geo['fixAt']], [1500.0, isNotNull]);
      await close(t, h);
    });
  });

  testWidgets('visit: a poor fix is shown with its ±m and the visit still saves with it', (t) async {
    final h = await start(t);
    final c = await pinned(t, h);
    fixAt(h, c, 1500);
    await workIn(t, h);
    unawaited(h.read(routerProvider).push('/visit/${c.serverId}'));
    await settle(t);
    final f = h.read(fmtProvider);
    expect(find.byKey(const Key('fix-banner-poor')), findsOneWidget);
    expect(bannerText(t, const Key('fix-banner-poor')), contains(l.fixPoor(f.distance(1500))));
    await t.tap(find.byType(ChoiceChip).at(3)); // not home
    await t.pump();
    await t.tap(find.byType(FilledButton).last);
    await settle(t);
    expect(find.byKey(const Key('action-location-dialog')), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    final db = h.read(databaseProvider);
    final visits = await dbRead(t, () => db.select(db.visits).get());
    expect(visits.single.accuracyM, 1500.0);
    final out = await dbRead(t, () => (db.select(db.outbox)..where((o) => o.entity.equals('visit'))).get());
    expect(((jsonDecode(out.single.payloadJson) as Map)['geo'] as Map)['accuracyM'], 1500.0);
    await close(t, h);
  });

  testWidgets('visit far from the pin with a rough fix: the same question as before, saying "about … ±m"; record anyway saves', (t) async {
    final h = await start(t);
    final c = await pinned(t, h);
    final lat = c.lat! + 0.0036; // about 400 m north
    (h.read(locationEngineProvider) as FakeLocationEngine).fix = GeoFix(lat: lat, lng: c.lng!, accuracyM: 300, fixAt: testNow);
    await workIn(t, h);
    unawaited(h.read(routerProvider).push('/visit/${c.serverId}'));
    await settle(t);
    await t.tap(find.byType(ChoiceChip).at(3)); // not home
    await t.pump();
    await t.tap(find.byType(FilledButton).last);
    await settle(t);
    final f = h.read(fmtProvider);
    final d = distanceMeters(lat, c.lng!, c.lat!, c.lng!);
    expect(find.byType(AlertDialog), findsOneWidget, reason: 'asked as before: the plain distance is beyond the radius');
    expect(find.text(l.farBodyRough(f.distance(d), f.distance(300))), findsOneWidget, reason: '400 − 300 m may be inside: uncertain');
    await t.tap(find.text(l.farConfirm));
    await settle(t);
    final db = h.read(databaseProvider);
    expect((await dbRead(t, () => db.select(db.visits).get())).single.accuracyM, 300.0);
    await close(t, h);
  });

  testWidgets('work-in: a poor fix still records it, and the saved snack says the fix is poor with its ±m', (t) async {
    final h = await start(t);
    final c = await pinned(t, h);
    fixAt(h, c, 1500);
    unawaited(h.read(routerProvider).push<void>('/attendance/work-in'));
    await settle(t);
    await t.tap(find.text(l.dutyStartWork));
    for (var i = 0; i < 40 && find.byKey(const Key('blocking-done')).evaluate().isEmpty; i++) {
      await settle(t, 1);
    }
    await settle(t, 12);
    expect(find.byKey(const Key('action-location-dialog')), findsNothing);
    final db = h.read(databaseProvider);
    final events = await dbRead(t, () => db.select(db.attendanceEvents).get());
    expect(events, hasLength(1));
    expect(events.single.accuracyM, 1500.0);
    expect(find.textContaining(l.fixPoor(h.read(fmtProvider).distance(1500))), findsOneWidget);
    await close(t, h);
  });

  testWidgets('off duty the lists read no location: no distance, a hint; after work-in distances come back', (t) async {
    final h = await start(t);
    final c = await pinned(t, h);
    fixAt(h, c, 20);
    h.read(routerProvider).go('/customers');
    await settle(t);
    expect(h.read(distancesAllowedProvider), isFalse);
    expect(find.byKey(const Key('distance-off-duty-hint')), findsOneWidget);
    expect(find.text(l.distanceOffDutyHint), findsOneWidget);
    final off = await dbRead(t, () => h.container.read(allCustomersProvider.future));
    expect(off, isNotEmpty, reason: 'the list works without distances');
    expect(off.where((x) => x.distanceM != null), isEmpty);
    expect(h.read(currentFixProvider).value, isNull);

    h.read(routerProvider).go('/today');
    await settle(t);
    expect(find.byKey(const Key('distance-off-duty-hint')), findsOneWidget);

    await workIn(t, h);
    await settle(t);
    expect(h.read(distancesAllowedProvider), isTrue);
    expect(find.byKey(const Key('distance-off-duty-hint')), findsNothing);
    final on = await dbRead(t, () => h.container.read(allCustomersProvider.future));
    expect(on.firstWhere((x) => x.id == c.serverId).distanceM, isNotNull);
    await close(t, h);
  });

  group('pinCheck from the server (contract 1.96.0)', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() => h.dispose());

    test('a pulled visit and a synced collection keep the server\'s answer; an older server sends none', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      final customer = (await db.select(db.customers).get()).first;
      await VisitPullHandler().upsert(db, 'v-9', {
        'clientId': 'vc-9', 'customerId': customer.serverId, 'checkInAt': '2026-11-15T03:00:00Z', 'outcome': 'not_home', //
        'geo': {'lat': 22.7, 'lng': 90.35, 'accuracyM': 800}, 'distanceToPinM': 250, 'pinCheck': 'uncertain',
      });
      await VisitPullHandler().upsert(db, 'v-10', {'clientId': 'vc-10', 'customerId': customer.serverId, 'checkInAt': '2026-11-15T03:30:00Z', 'outcome': 'not_home'});
      final visits = {for (final v in await db.select(db.visits).get()) v.clientId: v};
      expect(visits['vc-9']!.pinCheck, 'uncertain');
      expect(visits['vc-10']!.pinCheck, isNull);

      final r = await h.read(recordCollectionProvider).call(
            CollectionInput(customerId: customer.serverId, customerName: 'T', customerCode: 'T-1', amountPoisha: 10000, method: PaymentMethod.cash),
            fix: GeoFix(lat: 22.7, lng: 90.35, accuracyM: 900, fixAt: testNow),
          );
      await h.read(syncEngineProvider).syncNow();
      final row = await (db.select(db.collections)..where((t) => t.clientId.equals(r.clientId))).getSingle();
      expect(row.pinCheck, isNull, reason: 'the phone never invents the server\'s answer');
      h.api.serverChange('collection', row.serverId!, {'id': row.serverId, 'clientId': r.clientId, 'status': 'received', 'amountPoisha': 10000, 'method': 'cash', 'pinCheck': 'far'});
      await h.read(syncEngineProvider).syncNow();
      expect((await (db.select(db.collections)..where((t) => t.clientId.equals(r.clientId))).getSingle()).pinCheck, 'far');
      h.api.serverChange('collection', row.serverId!, {'id': row.serverId, 'clientId': r.clientId, 'status': 'received', 'pinCheck': 'somewhere_new'});
      await h.read(syncEngineProvider).syncNow();
      expect((await (db.select(db.collections)..where((t) => t.clientId.equals(r.clientId))).getSingle()).pinCheck, isNull);
    });

    test('the office\'s visit list uses the server\'s pinCheck: no pin and a ±800 m fix are no longer "near"', () {
      AdminVisit row(Map<String, dynamic> j) => AdminVisit.fromJson({'id': 'v', 'customerId': 'c', 'userId': 'u', 'outcome': 'other', ...j}, 'en');
      const geo = {'lat': 22.71, 'lng': 90.36, 'accuracyM': 800};
      expect(row({'geo': geo, 'distanceToPinM': 250, 'pinCheck': 'uncertain'}).kind(), VisitPlaceKind.uncertain);
      expect(row({'geo': geo, 'pinCheck': 'no_pin'}).kind(), VisitPlaceKind.noPin);
      expect(row({'geo': geo, 'distanceToPinM': 20, 'pinCheck': 'near'}).kind(farM: 10), VisitPlaceKind.near, reason: 'the server\'s answer wins');
      expect(row({'geo': geo, 'distanceToPinM': 900, 'pinCheck': 'far'}).kind(), VisitPlaceKind.far);
      expect(row({'geo': {...geo, 'mock': true}, 'pinCheck': 'near'}).kind(), VisitPlaceKind.mock, reason: 'mock first, as before');
      expect(row({'geo': geo}).kind(), VisitPlaceKind.near, reason: 'an older server: as before');
    });
  });
}

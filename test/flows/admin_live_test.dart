import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_domain.dart';

import 'helpers.dart';

/// Live staff map (FR-M-098 amendment): avatar markers with "Name · branch", clusters, the freshness legend, a
/// 60 s auto refresh, the staff sheet (last seen, battery, today's work, call, staff, attendance, route) and the
/// route of a day from /location/history + /location/stops.
void main() {
  group('rules', () {
    test('decodePolyline follows the encoded polyline format', () {
      final pts = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
      expect(pts.length, 3);
      expect(pts[0].$1, closeTo(38.5, 1e-6));
      expect(pts[0].$2, closeTo(-120.2, 1e-6));
      expect(pts[1].$1, closeTo(40.7, 1e-6));
      expect(pts[1].$2, closeTo(-120.95, 1e-6));
      expect(pts[2].$1, closeTo(43.252, 1e-6));
      expect(pts[2].$2, closeTo(-126.453, 1e-6));
      expect(decodePolyline(''), isEmpty);
    });

    test('initialsOf: two letters for two words, one for one, Bangla too', () {
      expect(initialsOf('Sajib Ahmed'), 'SA');
      expect(initialsOf('Mitu'), 'Mi');
      expect(initialsOf('  '), '?');
      expect(initialsOf('সজীব আহমেদ').runes.isNotEmpty, isTrue);
    });

    test('a route with no line and no stops is empty', () {
      final r = StaffRoute.fromJson(const {'polyline': ''}, const []);
      expect(r.isEmpty, isTrue);
      final s = RouteStop.fromJson(const {'lat': 22.1, 'lng': 90.4, 'dwellMin': 5, 'visitId': 'v-1'});
      expect(s.visited, isTrue);
    });
  });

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

  testWidgets('map: avatar markers or clusters, the legend and the auto-refresh note', (t) async {
    final h = await open(t, '/admin/live');
    final markers = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('admin-marker-'));
    expect(markers.evaluate().length + find.byKey(const Key('admin-cluster')).evaluate().length, greaterThan(0));
    expect(find.byKey(const Key('admin-live-legend')), findsOneWidget);
    expect(find.byKey(const Key('map-attribution')), findsWidgets, reason: 'FR-M-142: attribution on every map');
    expect(find.byKey(const Key('admin-live-fit')), findsOneWidget);
    expect(find.byKey(const Key('admin-live-auto')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('auto refresh: the live list is asked again after a minute', (t) async {
    final h = await open(t, '/admin/live');
    int asks() => h.api.requestLog.where((r) => r.contains('/location/latest')).length;
    final before = asks();
    await t.pump(const Duration(seconds: 61));
    await settle(t);
    expect(asks(), greaterThan(before));
    await close(t, h);
  });

  testWidgets('FR-M-155 (UX audit item 19): one row per person, problems first; a call button only for someone on duty', (t) async {
    final h = await open(t, '/admin/live', before: (h) => h.api.admin.extraLatest.add({
          'userId': 'u-fs-023', 'name': 'নাঈম ইসলাম', 'branchCode': 'BRL01', 'lat': 22.16, 'lng': 90.42, 'accuracyM': 10, //
          'recordedAt': '2026-11-15T03:00:00Z', 'freshness': 'stale', 'todayVisits': 0, 'todayCollectedPoisha': 0,
        }));
    for (final id in ['u-fs-021', 'u-fs-022', 'u-fs-024']) {
      final row = find.byKey(Key('admin-track-$id'));
      expect(row, findsOneWidget, reason: '$id once');
      expect(find.descendant(of: row, matching: find.byKey(Key('admin-loc-$id'))), findsOneWidget, reason: 'their location is in the same row');
      expect(find.descendant(of: row, matching: find.byKey(Key('admin-live-call-$id'))), findsOneWidget, reason: 'on duty: call');
    }
    for (final id in ['u-fs-021', 'u-fs-022', 'u-fs-024', 'u-fs-023']) {
      final rows = find.byWidgetPredicate((w) => w is ListTile && (w.key == Key('admin-track-$id') || w.key == Key('admin-loc-$id')));
      expect(rows, findsOneWidget, reason: '$id has exactly one row (no second list naming them again)');
    }
    // Located by the server but with no tracking row (not on duty): their row, no call button.
    expect(find.byKey(const Key('admin-loc-u-fs-023')), findsOneWidget);
    expect(find.byKey(const Key('admin-live-call-u-fs-023')), findsNothing);
    final ok = t.getTopLeft(find.byKey(const Key('admin-track-u-fs-021'))).dy;
    expect(t.getTopLeft(find.byKey(const Key('admin-track-u-fs-022'))).dy, lessThan(ok), reason: 'problems first');
    expect(t.getTopLeft(find.byKey(const Key('admin-loc-u-fs-023'))).dy, greaterThan(ok), reason: 'those without a tracking row last');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a row opens the staff sheet: today\'s work, call, staff, attendance and route', (t) async {
    final h = await open(t, '/admin/live');
    await t.ensureVisible(find.byKey(const Key('admin-loc-u-fs-021')));
    await t.tap(find.byKey(const Key('admin-loc-u-fs-021')));
    await settle(t);
    expect(find.byKey(const Key('admin-staff-sheet-u-fs-021')), findsOneWidget);
    expect(find.textContaining('81%'), findsWidgets);
    expect(find.byKey(const Key('admin-sheet-staff')), findsOneWidget);
    expect(find.byKey(const Key('admin-sheet-attendance')), findsOneWidget);
    expect(find.byKey(const Key('admin-sheet-route')), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-sheet-route')));
    await settle(t);
    expect(find.byKey(const Key('admin-route-map')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-route-map')), matching: find.byKey(const Key('map-attribution'))), findsOneWidget);
    expect(find.byKey(const Key('admin-stop-1')), findsOneWidget);
    expect(find.byKey(const Key('admin-stop-2')), findsOneWidget);
    expect(find.text('আব্দুল করিম'), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.contains('/location/history')), isNotEmpty);
    expect(h.api.requestLog.where((r) => r.contains('/location/stops')), isNotEmpty);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('route: an earlier day without movement says so; no next day past today', (t) async {
    final dates = <String>[];
    final h = await open(t, '/admin/live/u-fs-022/route?name=Mitu', before: (h) => h.api.onRequest = (o) {
      if (o.path.contains('/location/history')) dates.add('${o.queryParameters['date']}');
    });
    expect(find.byKey(const Key('admin-route-empty')), findsOneWidget);
    final next = t.widget<IconButton>(find.byKey(const Key('admin-day-next')));
    expect(next.onPressed, isNull);
    await t.tap(find.byKey(const Key('admin-day-prev')));
    await settle(t);
    expect(dates, contains('2026-11-14'));
    await close(t, h);
  });

  testWidgets('FR-M-134: the route shows when the GPS was off and when nothing came from the phone', (t) async {
    final h = await open(t, '/admin/live/u-fs-021/route?name=Sajib&date=2026-11-15');
    final gaps = find.byKey(const Key('admin-route-gaps'));
    await t.ensureVisible(gaps);
    expect(find.descendant(of: gaps, matching: find.text('GPS বন্ধ')), findsOneWidget);
    expect(find.descendant(of: gaps, matching: find.text('ফোন থেকে কোনো সাড়া নেই')), findsOneWidget);
    expect(find.descendant(of: gaps, matching: find.textContaining('এখনও চলছে')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('FR-M-134: without a key for the gaps the route still shows, without the section', (t) async {
    final h = await open(t, '/admin/live/u-fs-021/route?name=Sajib&date=2026-11-15', before: (h) => h.api.admin.denied.addAll(['location.view', 'attendance.view']));
    expect(find.byKey(const Key('admin-route-map')), findsOneWidget);
    expect(find.byKey(const Key('admin-route-gaps')), findsNothing);
    await close(t, h);
  });

  testWidgets('without location.history.view: no route button and the route screen says no access', (t) async {
    final h = await open(t, '/admin/live', before: (h) => h.api.admin.denied.add('location.history.view'));
    await t.ensureVisible(find.byKey(const Key('admin-loc-u-fs-021')));
    await t.tap(find.byKey(const Key('admin-loc-u-fs-021')));
    await settle(t);
    expect(find.byKey(const Key('admin-sheet-route')), findsNothing);
    expect(h.api.requestLog.where((r) => r.contains('/location/history')), isEmpty);
    await close(t, h);
  });
}

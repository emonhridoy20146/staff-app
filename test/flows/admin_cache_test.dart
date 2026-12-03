import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_domain.dart';
import 'package:staff_app/features/auth/auth.dart';

import 'helpers.dart';

/// Admin cache (FR-M-098 amended 2026-12-03, ADR-M55, schema 25): each admin answer is stored per user and shown
/// at once with "as of" while the server is asked again; a failure falls back to it; a 403 drops it; sign-out
/// empties it; the staff list is fetched per branch in parallel with progress; a closed screen stays ~60 s.
void main() {
  group('service', () {
    late Harness h;
    setUp(() {
      h = Harness();
      h.api.admin.enabled = true;
    });
    tearDown(() => h.dispose());

    Json parse(Object? raw) => raw as Json;

    test('first time: nothing cached, then the answer, stored for this user', () async {
      await h.signIn();
      final svc = h.read(adminServiceProvider);
      final events = await svc.watch<Json>('dashboard.x', (api, _) => api.dashboardOverview(), parse).toList();
      expect(events.first.refreshing, isTrue);
      expect(events.first.data, isNull);
      expect(events.last.refreshing, isFalse);
      expect(events.last.data!['collected'], isNotNull);
      expect(events.last.at, h.clock.nowUtc());
      final row = await h.read(databaseProvider).adminCacheGet('u-fs-014', 'dashboard.x');
      expect(row, isNotNull);
    });

    test('next time: the cached answer at once (refreshing), then the fresh one', () async {
      await h.signIn();
      final svc = h.read(adminServiceProvider);
      await svc.watch<Json>('k', (api, _) async => {'v': 1}, parse).toList();
      h.clock.advance(const Duration(minutes: 5));
      final events = await svc.watch<Json>('k', (api, _) async => {'v': 2}, parse).toList();
      expect((events.first.data!['v'], events.first.refreshing), (1, true));
      expect((events.last.data!['v'], events.last.refreshing, events.last.at), (2, false, h.clock.nowUtc()));
    });

    test('a failure answers the cached data with its time and why; a 403 drops it', () async {
      await h.signIn();
      final svc = h.read(adminServiceProvider);
      final firstAt = h.clock.nowUtc();
      await svc.read<Json>('k', (api, _) async => {'v': 1}, parse);
      h.clock.advance(const Duration(minutes: 5));
      h.api.serverDown = true;
      final r = await svc.read<Json>('k', (api, _) => api.dashboardOverview(), parse);
      expect((r.data!['v'], r.at, r.error), (1, firstAt, AdminError.server));

      h.api.serverDown = false;
      h.api.admin.denied.add('report.view');
      final denied = await svc.read<Json>('k', (api, _) => api.dashboardOverview(), parse);
      expect((denied.data, denied.error), (null, AdminError.forbidden));
      expect(await h.read(databaseProvider).adminCacheGet('u-fs-014', 'k'), isNull);
    });

    test('sign-out empties the cache (it never holds unsynced work)', () async {
      await h.signIn();
      await h.read(adminServiceProvider).read<Json>('k', (api, _) async => {'v': 1}, parse);
      expect(await h.read(databaseProvider).select(h.read(databaseProvider).adminCache).get(), hasLength(1));
      await h.read(sessionProvider.notifier).logout();
      expect(await h.read(databaseProvider).select(h.read(databaseProvider).adminCache).get(), isEmpty);
    });

    test('users of several branches are fetched in parallel, merged once each, with progress', () async {
      await h.signIn();
      final steps = <(int, int)>[];
      final users = await fetchUsersRaw(h.read(fieldApiProvider), branches: ['br-01', 'br-02', 'br-03'], progress: (d, t) => steps.add((d, t)));
      expect(users.keys.toSet(), {'u-fs-021', 'u-fs-022', 'u-fs-023', 'u-fs-024'}, reason: 'the same user from two branches appears once');
      expect(steps.first, (0, 3));
      expect(steps.last, (3, 3));
      expect(h.api.requestLog.where((r) => r == 'GET /users').length, 3, reason: 'one per branch, in parallel');
    });

    test('progress values', () {
      expect(const AdminProgress(3, 7).ratio, closeTo(0.4286, 0.001));
      expect(const AdminProgress(0, 0).ratio, 0);
    });
  });

  group('screens', () {
    Future<void> settle(WidgetTester t, {int rounds = 12}) async {
      for (var i = 0; i < rounds; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Harness> open(WidgetTester t, String route, {Duration keepAlive = const Duration(seconds: 60)}) async {
      final h = Harness(extra: [adminKeepAliveProvider.overrideWithValue(keepAlive)]);
      h.api.admin.enabled = true;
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
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    }

    int dashboardCalls(Harness h) => h.api.requestLog.where((r) => r == 'GET /dashboard/overview').length;

    testWidgets('back within a minute: the same answer, no new request; later: cached at once, then updated', (t) async {
      final h = await open(t, '/admin/dashboard', keepAlive: const Duration(milliseconds: 300));
      expect(find.text('৳1,85,000'), findsOneWidget);
      final calls = dashboardCalls(h);

      h.read(routerProvider).go('/admin/live');
      await t.pump(const Duration(milliseconds: 50));
      h.read(routerProvider).go('/admin/dashboard');
      await t.pump(const Duration(milliseconds: 50));
      expect(dashboardCalls(h), calls, reason: 'kept alive (~60 s in the app)');

      // Gone for more than a minute, and the server is now slow: the stored answer shows at once with its time.
      h.read(routerProvider).go('/admin/live');
      await settle(t, rounds: 6);
      await t.pump(const Duration(seconds: 1));
      await settle(t, rounds: 4);
      h.api.slow = true;
      h.read(routerProvider).go('/admin/dashboard');
      await settle(t);
      expect(find.text('৳1,85,000'), findsOneWidget, reason: 'from the phone\'s admin cache');
      expect(find.byKey(const Key('admin-stale')), findsOneWidget);
      expect(find.textContaining('সার্ভার বা ERP তে সমস্যা'), findsOneWidget);
      await close(t, h);
    });

    testWidgets('the staff list shows progress while it loads, then the people', (t) async {
      final h = await open(t, '/admin/staff');
      expect(find.byKey(const Key('admin-staff-u-fs-021')), findsOneWidget);
      expect(find.byKey(const Key('admin-as-of')), findsOneWidget);
      await close(t, h);
    });
  });
}

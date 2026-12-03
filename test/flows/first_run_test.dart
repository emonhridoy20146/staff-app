import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/api/field_api.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/auth/auth.dart';

import 'helpers.dart';

/// First login (owner report 2026-12-03: the download stayed on "connecting", then said "network error"): every
/// snapshot page is retried on a timeout, a 5xx or a lost connection; the cursor is saved after each page so a
/// retry or a restart continues; the app opens after the first page and the rest downloads in the background with
/// its progress on Home; a failure says which kind it was.
void main() {
  Harness harness({int pageSize = 3}) {
    final h = Harness(extra: [snapshotRetryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero, Duration.zero])]);
    h.api.bootstrapPageSize = pageSize;
    return h;
  }

  Future<void> upToDownload(Harness h) async {
    await h.read(uiPrefsProvider.notifier).update(const UiPrefs(language: 'bn'));
    final s = h.read(sessionProvider.notifier);
    await s.restore();
    await s.login('01712345678', 'demo1234');
    await s.changePassword('demo1234', 'newpass123');
    await s.setPin('2580');
    await s.acceptConsent();
    await s.finishPrimer();
  }

  Future<int> customers(Harness h) async {
    final db = h.read(databaseProvider);
    return (await db.select(db.customers).get()).length;
  }

  test('snapshot pages ask for 50 and wait longer than the server may take', () async {
    final h = harness();
    await h.signIn();
    expect(h.api.bootstrapQueries.first['limit'], 50);
    expect(syncLongTimeout > const Duration(seconds: 60), isTrue, reason: 'field-api allows a 60 s call');
    await h.dispose();
  });

  test('a page that times out twice is asked again and the download completes', () async {
    final h = harness();
    h.api.bootstrapFailures = 2;
    await h.signIn();
    final engine = h.read(syncEngineProvider);
    expect(engine.current.lastErrorCode, isNull);
    expect(h.read(sessionProvider).stage, SessionStage.ready);
    expect(await customers(h), greaterThan(3));
    expect(h.api.bootstrapQueries.where((q) => q['cursor'] == null).length, 3, reason: 'the first page, asked three times');
    expect(await engine.snapshotEssentialsIn(), isFalse, reason: 'nothing left to resume');
    await h.dispose();
  });

  test('a disposed engine stops the background download part-way: never marked done, the saved page stays', () async {
    final h = harness();
    await upToDownload(h);
    h.api.latency = const Duration(milliseconds: 15);
    await h.read(sessionProvider.notifier).runBootstrap();
    final engine = h.read(syncEngineProvider);
    expect(await engine.snapshotEssentialsIn(), isTrue, reason: 'in the app; the rest is downloading');
    await engine.dispose(); // sign-out or a test's teardown while pages are still coming
    await engine.idle;
    final asked = h.api.bootstrapQueries.length;
    final meta = (await h.read(databaseProvider).select(h.read(databaseProvider).syncMeta).get()).single;
    expect(meta.bootstrapDone, isFalse, reason: 'a stopped download is not a finished one');
    expect(await engine.snapshotEssentialsIn(), isTrue, reason: 'the saved page is kept for the next run');
    await engine.kick();
    expect(h.api.bootstrapQueries.length, asked, reason: 'a disposed engine starts nothing');
    await h.dispose();
  });

  test('a failure after the first page lets the user in; the next run continues from the saved page', () async {
    final h = harness();
    h.api.bootstrapFailFrom = 6;
    h.api.bootstrapFailures = 99;
    await upToDownload(h);
    await h.read(sessionProvider.notifier).runBootstrap();
    final engine = h.read(syncEngineProvider);
    await engine.idle;
    expect(h.read(sessionProvider).stage, SessionStage.ready, reason: 'into the app after the first page');
    expect(engine.current.lastErrorKind, ApiFailureKind.timeout);
    expect(await engine.snapshotEssentialsIn(), isTrue);
    final meta = (await h.read(databaseProvider).select(h.read(databaseProvider).syncMeta).get()).single;
    expect(meta.bootstrapDone, isFalse);
    final before = await customers(h);

    // The app restarts: the session stays in, and the next kick resumes at the saved page.
    h.api.bootstrapFailures = 0;
    h.api.bootstrapQueries.clear();
    await h.read(sessionProvider.notifier).restore();
    expect(h.read(sessionProvider).stage, isNot(SessionStage.needsBootstrap));
    await engine.kick();
    expect(h.api.bootstrapQueries.first['cursor'], 'b6', reason: 'not from the start');
    expect(engine.current.lastErrorCode, isNull);
    expect(await customers(h), greaterThanOrEqualTo(before));
    expect(await engine.snapshotEssentialsIn(), isFalse);
    final done = (await h.read(databaseProvider).select(h.read(databaseProvider).syncMeta).get()).single;
    expect(done.bootstrapDone, isTrue);
    expect(int.tryParse(done.pullCursor ?? ''), isNotNull);
    await h.dispose();
  });

  test('the first page failing every time keeps the download screen, saying why (no internet / slow / server)', () async {
    for (final (kind, expected) in [('offline', ApiFailureKind.offline), ('timeout', ApiFailureKind.timeout), ('server', ApiFailureKind.server)]) {
      final h = harness();
      h.api.bootstrapFailKind = kind;
      h.api.bootstrapFailures = 99;
      await upToDownload(h);
      await h.read(sessionProvider.notifier).runBootstrap();
      expect(h.read(sessionProvider).stage, SessionStage.needsBootstrap, reason: kind);
      expect(h.read(syncEngineProvider).current.lastErrorKind, expected, reason: kind);
      h.api.bootstrapFailures = 0;
      await h.read(sessionProvider.notifier).runBootstrap();
      await h.read(syncEngineProvider).idle;
      expect(h.read(sessionProvider).stage, SessionStage.ready, reason: '$kind: a retry gets through');
      await h.dispose();
    }
  });

  test('a saved cursor the server refuses (400) starts the snapshot over once', () async {
    final h = harness();
    h.api.bootstrapFailFrom = 3;
    h.api.bootstrapFailures = 99;
    await upToDownload(h);
    await h.read(sessionProvider.notifier).runBootstrap();
    final engine = h.read(syncEngineProvider);
    await engine.idle;
    h.api.bootstrapFailures = 0;
    h.api.rejectBootstrapCursor = true;
    h.api.bootstrapQueries.clear();
    await engine.kick();
    expect(h.api.bootstrapQueries.first['cursor'], 'b3');
    expect(h.api.bootstrapQueries[1]['cursor'], isNull, reason: 'from the start');
    expect(engine.current.lastErrorCode, isNull);
    expect((await h.read(databaseProvider).select(h.read(databaseProvider).syncMeta).get()).single.bootstrapDone, isTrue);
    await h.dispose();
  });

  test('the outbox goes up before a background download continues', () async {
    final h = harness();
    h.api.bootstrapFailFrom = 3;
    h.api.bootstrapFailures = 99;
    await upToDownload(h);
    await h.read(sessionProvider.notifier).runBootstrap();
    final engine = h.read(syncEngineProvider);
    await engine.idle;
    h.api.bootstrapFailures = 0;
    h.api.requestLog.clear();
    await engine.kick();
    final push = h.api.requestLog.indexWhere((r) => r == 'POST /sync/push');
    final snap = h.api.requestLog.indexWhere((r) => r == 'GET /sync/bootstrap');
    expect(snap, greaterThanOrEqualTo(0));
    if (push >= 0) expect(push < snap, isTrue);
    await h.dispose();
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Home shows the paused download with its count; a tap continues it', (t) async {
    final h = harness();
    h.api.bootstrapFailFrom = 6;
    h.api.bootstrapFailures = 99;
    await t.runAsync(() async {
      await upToDownload(h);
      await h.read(sessionProvider.notifier).runBootstrap();
      await h.read(syncEngineProvider).idle;
    });
    t.view.physicalSize = const Size(412, 1400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go('/today');
    await settle(t);
    // The app's own start-up sync tries again (and fails again) first.
    await t.runAsync(() => h.read(syncEngineProvider).idle);
    await settle(t);
    expect(find.byKey(const Key('snapshot-chip')), findsOneWidget);
    expect(find.textContaining('ডাউনলোড থেমে আছে · এ পর্যন্ত 6'), findsOneWidget);
    h.api.bootstrapFailures = 0;
    await t.tap(find.byKey(const Key('snapshot-chip')));
    await settle(t, rounds: 20);
    await t.runAsync(() => h.read(syncEngineProvider).idle);
    await settle(t);
    expect(find.byKey(const Key('snapshot-chip')), findsNothing, reason: 'complete: the chip goes');
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  testWidgets('the download screen says the server is slow and how much is already saved', (t) async {
    final h = harness();
    h.api.bootstrapFailures = 99;
    await t.runAsync(() => upToDownload(h));
    t.view.physicalSize = const Size(412, 1000) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 20);
    expect(find.byKey(const Key('bootstrap-failed')), findsOneWidget);
    expect(find.textContaining('সার্ভার ধীরে উত্তর দিচ্ছে'), findsOneWidget);
    expect(find.text('ইন্টারনেট সংযোগ নেই। সংযোগ দিয়ে আবার চেষ্টা করুন; যা নামানো হয়েছে সেখান থেকে চলবে।'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });
}

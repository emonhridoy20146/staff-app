import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/format/digits.dart';
import 'package:staff_app/core/notifications/push_sync.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/sync/fresh_pull.dart';

import 'helpers.dart';

/// FR-M-088 (contract 1.56.0): the pull gesture on Home and the customer list asks the server to read the ERP
/// first (`GET /sync/pull?fresh=true`) and ends with a short line; Home shows when the ERP was last read; a
/// data-only "sync" push runs a normal pull. Offline nothing is blocked.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> start(WidgetTester t, {String route = '/today'}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 892) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go(route);
    await settle(t);
    return h;
  }

  Future<void> pull(WidgetTester t) async {
    final indicator = find.byType(RefreshIndicator).hitTestable();
    var done = false;
    unawaited(t.widget<RefreshIndicator>(indicator.first).onRefresh().whenComplete(() => done = true));
    for (var i = 0; i < 60 && !done; i++) {
      await settle(t, rounds: 1);
    }
    expect(done, isTrue, reason: 'the refresh finishes');
    await settle(t, rounds: 2);
  }

  /// Runs [f] to its end while pumping (an app sync may already be running in the test's fake zone).
  Future<T> drive<T>(WidgetTester t, Future<T> Function() f) async {
    T? value;
    var done = false;
    unawaited(f().then((v) {
      value = v;
      done = true;
    }));
    for (var i = 0; i < 60 && !done; i++) {
      await settle(t, rounds: 1);
    }
    expect(done, isTrue, reason: 'finishes');
    return value as T;
  }

  Future<void> finish(WidgetTester t) async {
    await t.pump(const Duration(seconds: 10));
    await t.pumpWidget(const SizedBox());
    await settle(t);
  }

  testWidgets('Home pull: fresh=true once, "updated from the ERP · just now", and the header line', (t) async {
    final h = await start(t);
    expect(find.byKey(const Key('home-erp-updated')), findsNothing, reason: 'no ERP time known before a pull');
    h.api.requestLog.clear();

    await pull(t);
    expect(h.api.freshPullCalls, 1);
    expect(find.text('ERP থেকে আপডেট হয়েছে · এইমাত্র'), findsOneWidget);
    expect(find.text('ERP আপডেট এইমাত্র'), findsOneWidget);
    expect(find.bySemanticsLabel('ERP থেকে শেষ আপডেট: এইমাত্র'), findsOneWidget);

    await finish(t);
  });

  testWidgets('the ERP did not answer: the pull still comes, the line says how old the data is', (t) async {
    final h = await start(t);
    final tenMinAgo = h.clock.nowUtc().subtract(const Duration(minutes: 10));
    h.api.erpSyncAnswer = {'ran': false, 'skipped': 'erp_unavailable', 'lastSyncAt': tenMinAgo.toIso8601String()};

    await pull(t);
    expect(find.text('ERP সাড়া দেয়নি, শেষ আপডেট 10 মিনিট আগে'), findsOneWidget);
    expect(find.text('ERP আপডেট 10 মিনিট আগে'), findsOneWidget);
    // With Bangla digits, as the owner wrote it.
    await t.runAsync(() => h.read(uiPrefsProvider.notifier).update(const UiPrefs(language: 'bn', digits: DigitStyle.bangla)));
    await settle(t);
    expect(find.text('ERP আপডেট ১০ মিনিট আগে'), findsOneWidget);
    await finish(t);
  });

  testWidgets('recent says so', (t) async {
    final h = await start(t);
    h.api.erpSyncAnswer = {'ran': false, 'skipped': 'recent', 'lastSyncAt': h.clock.nowUtc().subtract(const Duration(seconds: 20)).toIso8601String()};
    await pull(t);
    expect(find.text('ERP-র তথ্য হালনাগাদ আছে · আপডেট এইমাত্র'), findsOneWidget);
    await finish(t);
  });

  testWidgets('busy says so', (t) async {
    final h = await start(t);
    h.api.erpSyncAnswer = {'ran': false, 'skipped': 'busy', 'lastSyncAt': h.clock.nowUtc().subtract(const Duration(hours: 2)).toIso8601String()};
    await pull(t);
    expect(find.text('ERP আপডেট চলছে, শেষ আপডেট 2 ঘণ্টা আগে'), findsOneWidget);
    await finish(t);
  });

  testWidgets('customer list pull and reload button send fresh=true', (t) async {
    final h = await start(t, route: '/customers');
    await pull(t);
    expect(h.api.freshPullCalls, 1);
    expect(find.text('ERP থেকে আপডেট হয়েছে · এইমাত্র'), findsOneWidget);
    await finish(t);
  });

  testWidgets('offline: a short line, the list stays, nothing is lost', (t) async {
    final h = await start(t);
    final db = h.read(databaseProvider);
    final outbox = (await t.runAsync(() => db.select(db.outbox).get()))!.length;
    h.api.offline = true;
    await pull(t);
    expect(find.text('ইন্টারনেট নেই। ফোনে রাখা তথ্য দেখানো হচ্ছে।'), findsOneWidget);
    expect(h.api.freshPullCalls, 0);
    expect((await t.runAsync(() => db.select(db.outbox).get()))!.length, outbox);
    expect(find.byType(RefreshIndicator), findsWidgets, reason: 'Home is still there');
    h.api.offline = false;
    await finish(t);
  });

  testWidgets('English text', (t) async {
    final h = await start(t);
    await t.runAsync(() => h.read(uiPrefsProvider.notifier).update(const UiPrefs(language: 'en')));
    await settle(t);
    await pull(t);
    expect(find.text('Updated from the ERP · just now'), findsOneWidget);
    expect(find.text('ERP update just now'), findsOneWidget);
    await finish(t);
  });

  testWidgets('"Sync now", other screens and the push never send fresh=true', (t) async {
    final h = await start(t);
    await drive(t, () => h.read(syncEngineProvider).syncNow());
    expect(h.api.freshPullCalls, 0);

    // A data-only "sync" push: a normal pull, nothing shown.
    h.api.requestLog.clear();
    expect(h.read(pushSyncTriggerProvider).handle({'type': 'sync', 'reason': 'erp', 'customerId': 'c-1001'}), isTrue);
    await drive(t, () => h.read(syncEngineProvider).kick(reason: 'test')); // waits for the run the push started
    expect(h.api.requestLog.where((r) => r == 'GET /sync/pull'), isNotEmpty);
    expect(h.api.freshPullCalls, 0);
    expect(find.byType(SnackBar), findsNothing);
    await finish(t);
  });

  testWidgets('the engine reports what the fresh pull did and keeps the ERP time', (t) async {
    final h = await start(t);
    final engine = h.read(syncEngineProvider);
    final r = await drive(t, engine.freshSync);
    expect(r.kind, FreshPullKind.updated);
    expect(r.lastSyncAt, h.clock.nowUtc());
    expect(await drive(t, engine.erpLastSyncAt), h.clock.nowUtc());
    // A second, plain sync keeps the stored time.
    await drive(t, engine.syncNow);
    expect(await drive(t, engine.erpLastSyncAt), h.clock.nowUtc());
    await finish(t);
  });
}

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/attendance/src/attendance_widgets.dart' show showCheckOutUploadResult;
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/l10n/app_localizations.dart';

import 'helpers.dart';

CollectionInput _cash(String customerId, int poisha) => CollectionInput(
      customerId: customerId,
      customerName: 'Test',
      customerCode: 'T-1',
      amountPoisha: poisha,
      method: PaymentMethod.cash,
    );

/// FR-M-103: every attendance event clears the backoff of queued work and uploads every queued photo; failed
/// (rejected) items, money included, stay exactly as they are.
void main() {
  group('attendance flush', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await h.dispose();
    });

    test('an attendance event sends queued work that sat in backoff; a failed money item is untouched', () async {
      h.api.selfieRequired = false;
      await h.signIn();
      final db = h.read(databaseProvider);
      h.api.offline = true;
      final waiting = await h.read(recordCollectionProvider).call(_cash('c-1002', 50000));
      final failed = await h.read(recordCollectionProvider).call(_cash('c-1003', 70000));
      await h.read(syncEngineProvider).kick();
      var w = await (db.select(db.outbox)..where((t) => t.mutationId.equals(waiting.clientId))).getSingle();
      expect(w.state, 'pending');
      expect(w.nextAttemptAt, isNotNull, reason: 'offline try put it in backoff');
      // A rejected money item (failed) that the user has not decided on.
      await (db.update(db.outbox)..where((t) => t.mutationId.equals(failed.clientId)))
          .write(const OutboxCompanion(state: Value('failed'), nextAttemptAt: Value(null)));

      h.api.offline = false;
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn);
      final left = await h.read(attendanceServiceProvider).lastFlush!;

      w = await (db.select(db.outbox)..where((t) => t.mutationId.equals(waiting.clientId))).getSingle();
      expect(w.state, 'done', reason: 'backoff cleared by the attendance event');
      final f = await (db.select(db.outbox)..where((t) => t.mutationId.equals(failed.clientId))).getSingle();
      expect(f.state, 'failed');
      expect(h.api.appliedPayloads.containsKey(failed.clientId), isFalse, reason: 'failed money is never auto-retried');
      expect(left, 1, reason: 'only the failed item is still unsynced');
    });

    test('a break event uploads every queued photo, not only its own', () async {
      h.api.selfieEvents = ['work_in'];
      await h.signIn();
      final db = h.read(databaseProvider);
      h.api.offline = true;
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
      await h.read(attendanceServiceProvider).lastFlush;
      expect(await (db.select(db.mediaQueue)..where((t) => t.state.equals('confirmed'))).get(), isEmpty);

      h.api.offline = false;
      h.clock.advance(const Duration(hours: 2));
      await h.read(attendanceServiceProvider).record(AttendanceEventType.breakStart); // no selfie of its own
      final left = await h.read(attendanceServiceProvider).lastFlush!;
      final pending = await (db.select(db.mediaQueue)..where((t) => t.state.isIn(['pending', 'failed']))).get();
      expect(pending, isEmpty, reason: 'the earlier selfie went with the break');
      expect(left, 0);
    });
  });

  group('check-out upload message', () {
    Future<void> pump(WidgetTester t, String lang, Future<int> Function() run, {double scale = 1.3}) async {
      await t.pumpWidget(MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(onPressed: () => showCheckOutUploadResult(c, run(), run, (n) => '$n'), child: const Text('go')),
          ),
        ),
      ));
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('bn: all uploaded', (t) async {
      await pump(t, 'bn', () async => 0);
      expect(find.text('সব কাজ আপলোড হয়েছে'), findsOneWidget);
      expect(find.byType(SnackBarAction), findsNothing);
    });

    testWidgets('en: all uploaded', (t) async {
      await pump(t, 'en', () async => 0);
      expect(find.text('All work is uploaded'), findsOneWidget);
    });

    testWidgets('bn: items left, retry runs the upload again and says the new result', (t) async {
      var calls = 0;
      await pump(t, 'bn', () async => ++calls == 1 ? 3 : 0);
      expect(find.text('3 টি কাজ এখনো বাকি — নেট পেলে নিজে থেকে যাবে'), findsOneWidget);
      final retry = find.text('আবার চেষ্টা');
      expect(retry, findsOneWidget);
      await t.tap(retry);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(calls, 2);
      expect(find.text('সব কাজ আপলোড হয়েছে'), findsOneWidget);
    });

    testWidgets('en: items left shows the retry action', (t) async {
      await pump(t, 'en', () async => 2);
      expect(find.textContaining('2 item(s) still waiting'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('unknown count: silent', (t) async {
      await pump(t, 'en', () async => -1);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}

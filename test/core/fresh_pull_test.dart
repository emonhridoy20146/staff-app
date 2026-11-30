import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/notifications/push_sync.dart';
import 'package:staff_app/core/sync/fresh_pull.dart';
import 'package:staff_app/core/time/clock.dart';

/// FR-M-088 (contract 1.56.0): reading `erpSync`, ERP ages, and the data-only "sync" push.
void main() {
  final t0 = DateTime.utc(2026, 11, 30, 8);

  group('erpSync from the server', () {
    test('parses every field', () {
      final e = ErpSyncOutcome.fromJson({'ran': false, 'skipped': 'erp_unavailable', 'coalesced': true, 'partial': true, 'lastSyncAt': '2026-11-30T08:02:40.000Z'});
      expect(e.ran, isFalse);
      expect(e.skipped, 'erp_unavailable');
      expect(e.coalesced, isTrue);
      expect(e.partial, isTrue);
      expect(e.lastSyncAt, DateTime.utc(2026, 11, 30, 8, 2, 40));
    });

    test('a pull page without erpSync has none', () {
      expect(SyncPullResponse.fromJson({'changes': [], 'nextCursor': '5', 'hasMore': false}).erpSync, isNull);
      expect(SyncPullResponse.fromJson({'changes': [], 'nextCursor': '5', 'hasMore': false, 'erpSync': {'ran': true, 'lastSyncAt': null}}).erpSync!.ran, isTrue);
    });

    test('customer freshness', () {
      final f = CustomerFreshness.fromJson({'source': 'cache', 'reason': 'timeout', 'erpFetchedAt': '2026-11-30T07:58:00.000Z'});
      expect(f.fromErp, isFalse);
      expect(f.reason, 'timeout');
      expect(CustomerFreshness.fromJson({'source': 'erp', 'erpFetchedAt': null}).fromErp, isTrue);
    });
  });

  group('classifyFreshPull', () {
    FreshPullKind kind(ErpSyncOutcome? e, {bool online = true, String? code}) => classifyFreshPull(erp: e, online: online, errorCode: code).kind;

    test('ran → updated, partial → partial', () {
      expect(kind(ErpSyncOutcome(ran: true, lastSyncAt: t0)), FreshPullKind.updated);
      expect(kind(const ErpSyncOutcome(ran: true, coalesced: true)), FreshPullKind.updated);
      expect(kind(const ErpSyncOutcome(ran: true, partial: true)), FreshPullKind.partial);
    });

    test('skipped reasons', () {
      expect(kind(const ErpSyncOutcome(ran: false, skipped: 'recent')), FreshPullKind.recent);
      expect(kind(const ErpSyncOutcome(ran: false, skipped: 'busy')), FreshPullKind.busy);
      expect(kind(const ErpSyncOutcome(ran: false, skipped: 'erp_unavailable')), FreshPullKind.erpUnavailable);
      expect(kind(const ErpSyncOutcome(ran: false, skipped: 'something_new')), FreshPullKind.synced);
    });

    test('offline and errors win over erpSync; no erpSync is a plain sync', () {
      expect(kind(const ErpSyncOutcome(ran: true), online: false), FreshPullKind.offline);
      final failed = classifyFreshPull(erp: null, online: true, errorCode: 'HTTP_500');
      expect(failed.kind, FreshPullKind.failed);
      expect(failed.code, 'HTTP_500');
      expect(kind(null), FreshPullKind.synced);
    });

    test('keeps lastSyncAt', () {
      expect(classifyFreshPull(erp: ErpSyncOutcome(ran: false, skipped: 'erp_unavailable', lastSyncAt: t0), online: true).lastSyncAt, t0);
    });
  });

  group('ErpAge', () {
    test('just now under a minute, then minutes, hours, days', () {
      expect(ErpAge.between(t0, t0.add(const Duration(seconds: 59))), isA<ErpAgeJustNow>());
      expect((ErpAge.between(t0, t0.add(const Duration(minutes: 10, seconds: 30))) as ErpAgeMinutes).n, 10);
      expect((ErpAge.between(t0, t0.add(const Duration(minutes: 59))) as ErpAgeMinutes).n, 59);
      expect((ErpAge.between(t0, t0.add(const Duration(hours: 3, minutes: 5))) as ErpAgeHours).n, 3);
      expect((ErpAge.between(t0, t0.add(const Duration(days: 2, hours: 1))) as ErpAgeDays).n, 2);
    });

    test('a server time slightly ahead of the phone is just now', () {
      expect(ErpAge.between(t0.add(const Duration(seconds: 20)), t0), isA<ErpAgeJustNow>());
    });
  });

  group('PushSyncTrigger (data-only "sync" push)', () {
    const msg = {'type': 'sync', 'reason': 'erp', 'customerId': 'c-1001'};

    testWidgets('only type sync is handled; at most one sync per 15 s, a burst folds into one trailing sync', (t) async {
      final clock = FixedClock(t0);
      var syncs = 0;
      final trigger = PushSyncTrigger(clock: clock, sync: () async => syncs++);
      addTearDown(trigger.dispose);

      Future<void> wait(Duration d) async {
        clock.advance(d);
        await t.pump(d);
      }

      expect(trigger.handle({'type': 'notice', 'id': 'n-1'}), isFalse);
      expect(syncs, 0);

      expect(trigger.handle(msg), isTrue);
      expect(syncs, 1, reason: 'the first one syncs at once');

      await wait(const Duration(seconds: 2));
      for (var i = 0; i < 5; i++) {
        expect(trigger.handle(msg), isTrue);
      }
      expect(syncs, 1, reason: 'inside the gap nothing starts');
      await wait(const Duration(seconds: 12));
      expect(syncs, 1);
      await wait(const Duration(seconds: 1));
      expect(syncs, 2, reason: 'one trailing sync 15 s after the first');

      await wait(const Duration(seconds: 30));
      expect(syncs, 2, reason: 'nothing more without a message');
      trigger.handle(msg);
      expect(syncs, 3, reason: 'after the gap a message syncs at once');
    });

    testWidgets('a failing sync is swallowed (the engine shows its own state)', (t) async {
      final trigger = PushSyncTrigger(clock: FixedClock(t0), sync: () async => throw StateError('offline'));
      addTearDown(trigger.dispose);
      expect(trigger.handle(msg), isTrue);
      await t.pump();
    });
  });
}

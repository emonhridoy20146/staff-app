import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/api/field_api.dart';
import 'package:staff_app/features/admin/src/admin_domain.dart';

/// Admin in the app (FR-M-098): the pure rules of the office screens.
void main() {
  ApiException http(int status, {String code = 'X', Json? details}) => ApiException(
        statusCode: status,
        isNetwork: status >= 500,
        problem: Problem(status: status, code: code, title: code, details: details),
        cause: DioException(requestOptions: RequestOptions()),
      );

  group('failures', () {
    test('only a missing connection is offline; a 5xx or a timeout is a server problem (owner report 2026-12-03)', () {
      expect(adminFailureOf(ApiException(isNetwork: true)).error, AdminError.offline);
      expect(adminFailureOf(ApiException.from(DioException.connectionError(requestOptions: RequestOptions(), reason: 'x'))).error, AdminError.offline);
      expect(adminFailureOf(http(503, code: 'ERP_UNAVAILABLE')).error, AdminError.server);
      expect(adminFailureOf(http(500)).error, AdminError.server);
      expect(adminFailureOf(ApiException.from(DioException.receiveTimeout(timeout: const Duration(seconds: 30), requestOptions: RequestOptions()))).error, AdminError.server);
    });

    test('403 is forbidden, 404 not found, 422 / 409 refused with the rule', () {
      expect(adminFailureOf(http(403, code: 'FORBIDDEN')).error, AdminError.forbidden);
      expect(adminFailureOf(http(404)).error, AdminError.notFound);
      final r = adminFailureOf(http(422, code: 'BUSINESS_RULE', details: {'rule': 'FUTURE_DATE'}));
      expect((r.error, r.rule), (AdminError.refused, 'FUTURE_DATE'));
      final locked = adminFailureOf(http(409, code: 'INVALID_STATE', details: {'reason': 'LOCKED'}));
      expect((locked.error, locked.rule), (AdminError.refused, 'LOCKED'));
    });

    test('anything else is a plain failure', () {
      expect(adminFailureOf(StateError('x')).error, AdminError.failed);
      expect(adminFailureOf(http(400)).error, AdminError.failed);
    });
  });

  group('override', () {
    test('the reason needs 5 to 500 characters after trimming', () {
      expect(overrideReasonValid('    abc  '), isFalse);
      expect(overrideReasonValid('ছুটিতে'), isTrue);
      expect(overrideReasonValid(' 12345 '), isTrue);
      expect(overrideReasonValid('x' * 501), isFalse);
    });

    test('today and earlier only (Dhaka business dates)', () {
      expect(overrideDateAllowed('2026-12-02', '2026-12-02'), isTrue);
      expect(overrideDateAllowed('2026-11-30', '2026-12-02'), isTrue);
      expect(overrideDateAllowed('2026-12-03', '2026-12-02'), isFalse);
    });

    test('status keys round-trip and unknown values stay unknown', () {
      for (final s in OverrideStatus.values) {
        expect(overrideStatusOf(overrideStatusKey(s)), s);
      }
      expect(overrideStatusOf('sick'), isNull);
    });
  });

  group('board', () {
    AdminDay day(String user, String status, {int late = 0, String? override}) => AdminDay.fromJson({
          'userId': user, 'businessDate': '2026-12-02', 'status': status, 'lateMin': late, 'lateKind': late > 0 ? 'small' : 'none', //
          'override': override == null ? null : {'status': override, 'reason': 'কারণ লেখা', 'byName': 'অ্যাডমিন', 'at': '2026-12-02T04:00:00Z'},
        });

    test('each status has its group; a late work-in still on duty is late', () {
      expect(boardGroupOf(day('a', 'on_duty')), BoardGroup.onDuty);
      expect(boardGroupOf(day('a', 'on_duty', late: 20)), BoardGroup.late);
      expect(boardGroupOf(day('a', 'on_break')), BoardGroup.onBreak);
      expect(boardGroupOf(day('a', 'not_started')), BoardGroup.notStarted);
      expect(boardGroupOf(day('a', 'weekly_off')), BoardGroup.off);
      expect(boardGroupOf(day('a', 'off_duty')), BoardGroup.done);
      expect(boardGroupOf(day('a', 'something_new')), BoardGroup.done);
    });

    test('an override decides the group', () {
      expect(boardGroupOf(day('a', 'on_duty', override: 'absent')), BoardGroup.absent);
      expect(boardGroupOf(day('a', 'not_started', override: 'leave')), BoardGroup.leave);
      expect(boardGroupOf(day('a', 'present', override: 'holiday')), BoardGroup.off);
    });

    test('groups in display order, people by name, unknown ids last', () {
      final g = groupBoard(
        [day('z', 'on_duty'), day('b', 'on_duty'), day('x', 'not_started'), day('a', 'on_duty')],
        {'a': 'করিম', 'b': 'আলম'},
      );
      expect(g.keys.toList(), [BoardGroup.onDuty, BoardGroup.notStarted]);
      expect(g[BoardGroup.onDuty]!.map((d) => d.userId), ['b', 'a', 'z']);
    });

    test('dates move across months and years', () {
      expect(shiftDate('2026-12-01', -1), '2026-11-30');
      expect(shiftDate('2026-12-31', 1), '2027-01-01');
    });
  });

  group('dashboard', () {
    test('the 1.45.0 shape: today, ERP posted and pending in ERP, attendance today', () {
      final k = DashboardKpis.fromJson({
        'date': '2026-12-02',
        'collected': {'totalPoisha': 100, 'count': 1, 'targetPoisha': 500},
        'collections': {
          'today': {'amountPoisha': 18500000, 'count': 42},
          'erpPosted': {'amountPoisha': 15600000, 'count': 36},
          'pendingInField': {'amountPoisha': 2900000, 'count': 6},
        },
        'attendanceToday': {'present': {'count': 3}, 'onDutyNow': {'count': 2}, 'absent': {'count': 1}},
        'cashInHand': {'amountPoisha': 9200000, 'count': 3},
        'erp': {'lastSuccessAt': '2026-12-02T03:56:00Z', 'outboxFailed': 2},
      });
      expect(k.collectedToday.poisha, 18500000);
      expect(k.pendingInField.poisha, 2900000);
      expect(k.targetPoisha, 500);
      expect((k.present, k.onDutyNow, k.absent), (3, 2, 1));
      expect(k.cashInHand.count, 3);
      expect(k.erpLastSuccessAt, DateTime.utc(2026, 12, 2, 3, 56));
      expect(k.erpOutboxFailed, 2);
    });

    test('an older server: the first figures are used and the new ones are zero, never a crash', () {
      final k = DashboardKpis.fromJson({
        'collected': {'totalPoisha': 700, 'count': 2},
        'attendance': {'present': 5, 'late': 1, 'absent': 2, 'onDutyNow': 4},
        'cash': {'onHandPoisha': 900, 'pendingDeposits': 1},
        'overdue': {'customers': 7, 'amountPoisha': 800},
      });
      expect(k.collectedToday.poisha, 700);
      expect((k.present, k.late, k.absent, k.onDutyNow), (5, 1, 2, 4));
      expect(k.cashInHand.poisha, 900);
      expect((k.overdue.count, k.overdue.poisha), (7, 800));
      expect(k.pendingInField.poisha, 0);
      expect(k.erpLastSuccessAt, isNull);
    });
  });

  group('live', () {
    test('battery as 0–1 or 0–100; freshness and tracking state keep unknown values safe', () {
      expect(StaffLocation.fromJson({'battery': 0.42}).batteryPercent, 42);
      expect(StaffLocation.fromJson({'battery': 87}).batteryPercent, 87);
      expect(StaffLocation.fromJson({}).batteryPercent, isNull);
      expect(freshnessOf('new_value'), Freshness.stale);
      final r = TrackingRow.fromJson({'userId': 'u', 'name': 'x', 'state': 'airplane'});
      expect((r.state, r.rawState), (TrackingState.unknown, 'airplane'));
    });

    test('problems first, then by name', () {
      final rows = sortTracking([
        TrackingRow.fromJson({'userId': '1', 'name': 'ক', 'state': 'ok'}),
        TrackingRow.fromJson({'userId': '2', 'name': 'খ', 'state': 'gps_off'}),
        TrackingRow.fromJson({'userId': '3', 'name': 'অ', 'state': 'tracking_lost'}),
      ]);
      expect(rows.map((r) => r.userId), ['3', '2', '1']);
    });

    test('a user name in the app language, falling back to the other', () {
      expect(userName({'name': {'bn': 'রাকিব', 'en': 'Rakib'}}, 'en'), 'Rakib');
      expect(userName({'name': {'bn': 'রাকিব', 'en': ''}}, 'en'), 'রাকিব');
      expect(userName({'id': 'u-1'}, 'bn'), 'u-1');
    });
  });
}

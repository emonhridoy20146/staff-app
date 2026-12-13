import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/customers/customers.dart';

import 'helpers.dart';

CollectionInput _cash(String customerId, int poisha) =>
    CollectionInput(customerId: customerId, customerName: 'Test', customerCode: 'T-1', amountPoisha: poisha, method: PaymentMethod.cash);

/// FR-M-113: "today" moves on at Dhaka midnight while the app stays open. It used to be read once per provider,
/// so the next morning Home still showed yesterday's date, money and attendance until the app was closed.
void main() {
  late Harness h;
  setUp(() => h = Harness());
  tearDown(() => h.dispose());

  /// Lets the stream providers deliver after a change.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('the date changes only when Dhaka midnight has passed, and tells its listeners once', () async {
    final seen = <String>[];
    h.container.listen(businessDateProvider, (_, d) => seen.add(d));
    final day1 = h.read(businessDateProvider);
    expect(day1, h.clock.businessDate());
    expect(h.read(businessDateProvider.notifier).check(), isFalse);

    // One second before Dhaka midnight: still the same day.
    h.clock.now = businessDayStartUtc(shiftBusinessDate(day1, 1)).subtract(const Duration(seconds: 1));
    expect(h.read(businessDateProvider.notifier).check(), isFalse);
    // Midnight in Dhaka is 18:00 UTC the day before: the new day starts there, not at UTC midnight.
    h.clock.advance(const Duration(seconds: 1));
    expect(h.read(businessDateProvider.notifier).check(), isTrue);
    expect(h.read(businessDateProvider.notifier).check(), isFalse);
    expect(h.read(todayProvider), shiftBusinessDate(day1, 1));
    expect(seen, [shiftBusinessDate(day1, 1)]);
  });

  test("collected today and attendance start again on the new day; yesterday's stay stored", () async {
    await h.signIn();
    final totals = <DayTotals>[];
    h.container.listen(todayTotalsProvider, (_, v) {
      if (v.value case final t?) totals.add(t);
    }, fireImmediately: true);
    final days = <AttendanceDay>[];
    h.container.listen(todayAttendanceProvider, (_, v) {
      if (v.value case final d?) days.add(d);
    }, fireImmediately: true);

    await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg());
    await h.read(recordCollectionProvider).call(_cash('c-1001', 150000));
    await settle();
    expect(totals.last.cash, 150000);
    expect(days.last.status, DayStatus.onDuty);

    // The phone stays on overnight: next morning, 09:00 Dhaka.
    final day1 = h.read(businessDateProvider);
    h.clock.now = businessDayStartUtc(shiftBusinessDate(day1, 1)).add(const Duration(hours: 9));
    expect(h.read(businessDateProvider.notifier).check(), isTrue);
    await settle();
    expect(totals.last.cash, 0, reason: "yesterday's money is not today's");
    expect(totals.last.count, 0);
    expect(days.last.status, DayStatus.notStarted, reason: 'a new day: work has not started');

    await h.read(recordCollectionProvider).call(_cash('c-1002', 50000));
    await settle();
    expect(totals.last.cash, 50000, reason: "today's collection shows under today");

    final db = h.read(databaseProvider);
    expect(await db.select(db.collections).get(), hasLength(2), reason: 'nothing is removed');
  });
}

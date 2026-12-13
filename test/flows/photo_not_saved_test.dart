import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/media/media.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/cash/src/record_deposit.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';

import 'helpers.dart';

/// FR-M-126: in a real build a photo that cannot be written to the phone is an error the person sees. It was kept in
/// memory only and lost when the app closed. Tests have no file system plugin, so every write fails here, as on a
/// full phone.
void main() {
  Harness real() => Harness(extra: [mediaMemoryFallbackProvider.overrideWithValue(false)]);

  test('a bank deposit whose slip cannot be stored saves nothing and locks nothing', () async {
    final h = real();
    await h.signIn();
    await h.read(recordCollectionProvider).call(const CollectionInput(customerId: 'c-1001', customerName: 'T', customerCode: 'T-1', amountPoisha: 50000, method: PaymentMethod.cash));
    final rd = h.read(recordDepositProvider);
    expect(await rd.call(shown: await rd.plan(), destination: 'bank', reference: 'SL-1', slipPhoto: testJpeg()), DepositSaveResult.photoNotSaved);
    final db = h.read(databaseProvider);
    expect(await db.select(db.deposits).get(), isEmpty);
    expect(await db.select(db.mediaQueue).get(), isEmpty);
    expect((await db.select(db.collections).get()).every((c) => c.depositId == null), isTrue, reason: 'the cash stays in hand');
    await h.dispose();
  });

  test('a work-in whose selfie cannot be stored saves nothing and says why', () async {
    final h = real();
    await h.signIn();
    await expectLater(
      h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg()),
      throwsA(isA<PhotoNotSaved>()),
    );
    final db = h.read(databaseProvider);
    expect(await db.select(db.attendanceEvents).get(), isEmpty);
    expect(await (db.select(db.outbox)..where((t) => t.entity.equals('attendance_event'))).get(), isEmpty);
    await h.dispose();
  });
}

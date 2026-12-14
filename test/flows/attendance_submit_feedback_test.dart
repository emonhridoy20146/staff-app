import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';

import 'helpers.dart';

/// FR-M-096: after the selfie, a blocking "হাজিরা দেওয়া হচ্ছে…" until the work-in is saved and queued, then a tick
/// and a snack; the button cannot be tapped twice.
void main() {
  testWidgets('work-in: blocking progress, then a tick and the saved snack; one event only', (t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 900) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    Future<void> settle([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    unawaited(h.read(routerProvider).push<void>('/attendance/work-in'));
    await settle();
    final start = find.text('কাজ শুরু');
    expect(start, findsOneWidget);
    await t.tap(start);
    await settle(3);
    // After the selfie: the blocking overlay while the photo is prepared and the work-in saved; the button spins.
    expect(find.byKey(const Key('blocking-busy')), findsOneWidget);
    expect(find.text('হাজিরা দেওয়া হচ্ছে…'), findsOneWidget);
    expect(find.byKey(const Key('button-spinner')), findsOneWidget);
    for (var i = 0; i < 40 && find.byKey(const Key('blocking-done')).evaluate().isEmpty; i++) {
      await settle(1);
    }
    expect(find.byKey(const Key('blocking-done')), findsOneWidget);
    expect(find.text('ফোনে সেভ হয়েছে'), findsOneWidget);
    await settle(12);
    expect(find.byType(AlertDialog), findsNothing);
    // 10:00 Dhaka, shift 09:00: saved and late in one snack, then the fix's grade and ±m (FR-M-143).
    expect(find.text('কাজ শুরু হয়েছে। নেট এলে অফিসে যাবে। আজ 1 ঘণ্টা late · অবস্থান নির্ভুল ±12 মি'), findsOneWidget);
    final db = h.read(databaseProvider);
    expect(await t.runAsync(() => db.select(db.attendanceEvents).get()), hasLength(1));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });
}

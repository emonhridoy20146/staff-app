import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/attendance/src/attendance_hub_screen.dart';

import 'helpers.dart';

/// FR-M-107 (owner request 2026-12-09; field-api FR-ATT-019, contract 1.79.0): the attendance screen keeps the duty
/// header and lists every date of the month under it: in, out, breaks, late, absent / leave / holiday / weekly off;
/// dates still to come muted; previous / next month by arrows or a swipe; offline it shows the cached month and says
/// how old it is. No rule texts.

Map<String, Object?> _day(String date, String status, {String? inAt, String? outAt, int breakMin = 0, List<Object> breaks = const [], int lateMin = 0, String lateKind = 'none'}) => {
      'businessDate': date,
      'status': status,
      'firstIn': inAt,
      'lastOut': outAt,
      'breakMin': breakMin,
      'breaks': breaks,
      'lateMin': lateMin,
      'lateKind': lateKind,
      'halfDay': lateKind == 'big',
      'flags': [if (lateKind == 'big') 'half_day'],
    };

/// December 2026 as the server answers on Wednesday the 9th, 10:00 Dhaka (contract 1.79.0).
Map<String, Object?> decemberAnswer() => {
      'month': '2026-12',
      'today': '2026-12-09',
      'days': [
        _day('2026-12-01', 'present', inAt: '2026-12-01T03:05:00Z', outAt: '2026-12-01T12:10:00Z', breakMin: 45, breaks: [
          {'start': '2026-12-01T06:00:00Z', 'end': '2026-12-01T06:30:00Z'},
          {'start': '2026-12-01T09:00:00Z', 'end': '2026-12-01T09:15:00Z'},
        ]),
        _day('2026-12-02', 'late', inAt: '2026-12-02T03:40:00Z', outAt: '2026-12-02T12:00:00Z', lateMin: 40, lateKind: 'small'),
        _day('2026-12-03', 'absent'),
        _day('2026-12-04', 'weekly_off'),
        _day('2026-12-05', 'leave'),
        _day('2026-12-06', 'holiday'),
        _day('2026-12-07', 'late', inAt: '2026-12-07T05:10:00Z', outAt: '2026-12-07T12:00:00Z', lateMin: 130, lateKind: 'big'),
        _day('2026-12-08', 'present', inAt: '2026-12-08T02:58:00Z', outAt: '2026-12-08T12:02:00Z'),
        _day('2026-12-09', 'not_started'),
      ],
      'upcoming': [
        for (var d = 10; d <= 31; d++)
          {
            'businessDate': '2026-12-$d',
            'kind': switch (d) { 11 || 18 || 25 => 'weekly_off', 16 => 'holiday', 22 => 'leave', _ => 'working' },
          },
      ],
      'summary': {'smallLateCount': 1, 'bigLateCount': 1, 'bigLateHalfDays': 1, 'smallLateAbsences': 0, 'bigLateAbsentDays': 0.5, 'lateDeductionDays': 0.5},
      'rules': {'bigLateAfterMin': 120, 'smallLatesPerAbsent': 3, 'bigLateIsHalfDay': true},
    };

void main() {
  Future<void> settle(WidgetTester t, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, {String lang = 'bn', bool dark = false, double scale = 1.0, double width = 412}) async {
    final h = Harness();
    await t.runAsync(() async {
      await h.signIn();
      await h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang, themeMode: dark ? ThemeMode.dark : ThemeMode.light));
      h.api.myMonths['2026-12'] = decemberAnswer();
      h.clock.now = DateTime.utc(2026, 12, 9, 4); // Wednesday 9 December, 10:00 Dhaka
    });
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = Size(width, 1400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go('/attendance');
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  Finder inDay(String date, Finder f) => find.descendant(of: find.byKey(Key('month-day-$date')), matching: f);

  /// Every time / duration cell is one line at this font scale (the owner's "no wrapping of times").
  void expectOneLineCells(WidgetTester t) {
    final cells = find.byWidgetPredicate((w) => w is Text && w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('month-cell-'));
    expect(cells, findsWidgets);
    for (final e in cells.evaluate()) {
      final p = e.renderObject! as RenderParagraph;
      final line = p.text.style!.fontSize! * MediaQuery.textScalerOf(e).scale(1) * 1.6;
      expect(p.size.height, lessThan(line), reason: '${(e.widget as Text).data} wraps');
      expect(p.didExceedMaxLines, isFalse);
    }
  }

  testWidgets('bn, light: the header stays, every date of the month with in / out / breaks / late and the day kind', (t) async {
    final h = await open(t);
    expect(find.byType(AttendanceHubScreen), findsOneWidget);
    // The duty header with the start-work button stays on top.
    expect(find.text('কাজ শুরু'), findsWidgets);
    // No rule texts (owner request).
    expect(find.byKey(const Key('late-rule')), findsNothing);
    expect(find.textContaining('পর্যন্ত late নয়'), findsNothing);
    expect(find.text('ডিসেম্বর 2026'), findsOneWidget);

    for (var d = 1; d <= 31; d++) {
      expect(find.byKey(Key('month-day-2026-12-${d.toString().padLeft(2, '0')}')), findsOneWidget);
    }
    expect(inDay('2026-12-01', find.byKey(const Key('month-mark-present'))), findsOneWidget);
    expect(inDay('2026-12-01', find.text('সকাল 9:05')), findsOneWidget);
    expect(inDay('2026-12-01', find.text('সন্ধ্যা 6:10')), findsOneWidget);
    expect(inDay('2026-12-01', find.text('45 মি (2টি)')), findsOneWidget, reason: 'two breaks, 45 minutes together');
    expect(inDay('2026-12-02', find.byKey(const Key('month-mark-late'))), findsOneWidget);
    expect(inDay('2026-12-02', find.text('40 মিনিট late')), findsOneWidget);
    expect(inDay('2026-12-02', find.byKey(const Key('late-badge-small'))), findsOneWidget);
    expect(inDay('2026-12-03', find.text('অনুপস্থিত')), findsOneWidget);
    expect(inDay('2026-12-04', find.text('সাপ্তাহিক ছুটি')), findsOneWidget);
    expect(inDay('2026-12-05', find.text('ছুটি')), findsOneWidget);
    expect(inDay('2026-12-06', find.text('ছুটির দিন')), findsOneWidget);
    expect(inDay('2026-12-07', find.byKey(const Key('month-mark-halfDay'))), findsOneWidget);
    expect(inDay('2026-12-07', find.text('2 ঘণ্টা 10 মিনিট late · অর্ধেক duty')), findsOneWidget);
    expect(inDay('2026-12-03', find.byKey(const Key('month-cell-in'))), findsNothing, reason: 'no times on a day without work');
    // Today
    expect(inDay('2026-12-09', find.byKey(const Key('month-today'))), findsOneWidget);
    expect(inDay('2026-12-09', find.byKey(const Key('month-mark-notStarted'))), findsOneWidget);

    // Dates still to come: muted, with the kind the server sent; no times.
    expect(inDay('2026-12-10', find.byKey(const Key('month-mark-upcoming'))), findsOneWidget);
    expect(inDay('2026-12-11', find.byKey(const Key('month-mark-weeklyOff'))), findsOneWidget);
    expect(inDay('2026-12-16', find.byKey(const Key('month-mark-holiday'))), findsOneWidget);
    expect(inDay('2026-12-22', find.byKey(const Key('month-mark-leave'))), findsOneWidget);
    final ctx = t.element(find.byKey(const Key('month-day-2026-12-20')));
    final cs = Theme.of(ctx).colorScheme;
    expect(t.widget<Container>(find.byKey(const Key('month-day-2026-12-20'))).color, cs.surfaceContainerLow);
    expect(t.widget<Container>(find.byKey(const Key('month-day-2026-12-08'))).color, isNull);
    final futureNumber = t.widget<Text>(inDay('2026-12-20', find.text('20')));
    expect(futureNumber.style!.color, cs.outline, reason: 'future dates in the muted colour');
    expect(find.bySemanticsLabel(RegExp('সামনের দিন: সাপ্তাহিক ছুটি')), findsNWidgets(3));
    expectOneLineCells(t);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('en, dark, font scale 1.3 on a 360 dp phone: times never wrap, nothing overflows', (t) async {
    final h = await open(t, lang: 'en', dark: true, scale: 1.3, width: 360);
    expect(find.text('Dec 2026'), findsOneWidget);
    expect(inDay('2026-12-01', find.text('45m (2)')), findsOneWidget);
    expect(inDay('2026-12-03', find.text('Absent')), findsOneWidget);
    expect(inDay('2026-12-04', find.text('Weekly off')), findsOneWidget);
    expect(inDay('2026-12-05', find.text('Leave')), findsOneWidget);
    expect(inDay('2026-12-06', find.text('Holiday')), findsOneWidget);
    expect(inDay('2026-12-16', find.text('Holiday')), findsOneWidget);
    expect(inDay('2026-12-10', find.text('Upcoming')), findsOneWidget);
    expect(inDay('2026-12-01', find.text('In')), findsOneWidget);
    expect(inDay('2026-12-01', find.text('Out')), findsOneWidget);
    expect(inDay('2026-12-01', find.text('Break')), findsOneWidget);
    expect(Theme.of(t.element(find.byKey(const Key('month-day-2026-12-01')))).brightness, Brightness.dark);
    expectOneLineCells(t);
    expect(t.getSize(find.byKey(const Key('month-prev'))).height, greaterThanOrEqualTo(48));
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('month switcher: arrows and swipe; one month ahead at most', (t) async {
    final h = await open(t);
    await t.tap(find.byKey(const Key('month-next')));
    await settle(t);
    expect(find.text('জানুয়ারি 2027'), findsOneWidget);
    // A month to come: every date muted, no late summary.
    expect(find.byKey(const Key('month-day-2027-01-31')), findsOneWidget);
    expect(find.byKey(const Key('month-mark-weeklyOff')), findsNWidgets(5), reason: 'the fake server: Fridays off');
    expect(find.byKey(const Key('late-summary')), findsNothing);
    expect(t.widget<IconButton>(find.byKey(const Key('month-next'))).onPressed, isNull);

    // Swipe right twice: back to November.
    await t.fling(find.byKey(const Key('month-day-2027-01-05')), const Offset(300, 0), 1200);
    await settle(t);
    expect(find.text('ডিসেম্বর 2026'), findsOneWidget);
    await t.fling(find.byKey(const Key('month-day-2026-12-05')), const Offset(300, 0), 1200);
    await settle(t);
    expect(find.text('নভেম্বর 2026'), findsOneWidget);
    expect(find.byKey(const Key('month-day-2026-11-30')), findsOneWidget);
    // Swipe left: December again.
    await t.fling(find.byKey(const Key('month-day-2026-11-05')), const Offset(-300, 0), 1200);
    await settle(t);
    expect(find.text('ডিসেম্বর 2026'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('offline: the fetched month shows from the phone with "অফলাইন — শেষ আপডেট", upcoming kinds included', (t) async {
    final h = await open(t);
    expect(find.byKey(const Key('month-stale')), findsNothing, reason: 'online and fresh');
    h.api.offline = true;
    await t.tap(find.byKey(const Key('month-prev')));
    await settle(t);
    expect(find.text('অফলাইন — এই মাস এখনো আনা হয়নি'), findsOneWidget, reason: 'November was never fetched');
    await t.tap(find.byKey(const Key('month-next')));
    await settle(t);
    expect(find.byKey(const Key('month-stale')), findsOneWidget);
    expect(find.textContaining('অফলাইন — শেষ আপডেট 9 ডিসেম্বর'), findsOneWidget);
    expect(inDay('2026-12-02', find.text('40 মিনিট late')), findsOneWidget);
    expect(inDay('2026-12-16', find.byKey(const Key('month-mark-holiday'))), findsOneWidget);
    expect(inDay('2026-12-03', find.text('অনুপস্থিত')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}

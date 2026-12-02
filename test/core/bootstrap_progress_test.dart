import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/sync/sync_engine.dart';
import 'package:staff_app/core/ui/sync_progress.dart';
import 'package:staff_app/l10n/app_localizations.dart';

import '../flows/helpers.dart';

/// FR-M-094: the first download's progress is made of real numbers only.
void main() {
  group('BootstrapProgress', () {
    test('0 before any page; moves on only with a later stage; 1 only on the last page', () {
      var p = const BootstrapProgress();
      expect((p.fraction, p.current, p.done), (0.0, null, false));
      p = p.add(['attendance_day'], last: false);
      expect(p.fraction, 0, reason: 'the first stage is still loading');
      p = p.add(List.filled(100, 'customer'), last: false);
      expect((p.current, p.counts['customer'], p.fraction), ('customer', 100, 2 / 7));
      p = p.add(['customer', 'attendance_day', 'something_new'], last: false);
      expect((p.current, p.counts['customer'], p.counts['something_new'], p.fraction), ('customer', 101, 1, 2 / 7),
          reason: 'an earlier or unknown entity never moves the bar');
      p = p.add(['visit'], last: true);
      expect((p.fraction, p.done), (1.0, true));
      expect(p.counts.keys, ['attendance_day', 'customer', 'something_new', 'visit']);
    });
  });

  test('the engine reports each page of the first download; the last says done', () async {
    final h = Harness();
    final seen = <BootstrapProgress>[];
    final sub = h.read(syncEngineProvider).status.listen((s) {
      if (s.bootstrap != null) seen.add(s.bootstrap!);
    });
    await h.signIn();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(seen.first.fraction, 0);
    expect(seen.last.done, isTrue);
    expect(seen.last.fraction, 1);
    expect(seen.last.counts['customer'], greaterThan(0));
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i].fraction, greaterThanOrEqualTo(seen[i - 1].fraction), reason: 'never goes back');
    }
    await sub.cancel();
    await h.dispose();
  });

  Future<void> pump(WidgetTester t, BootstrapProgress p, {String lang = 'bn'}) => t.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SyncProgressView(progress: p)),
        ),
      ));

  testWidgets('shows the percentage, what is loading with its count, and every entity so far', (t) async {
    final p = const BootstrapProgress().add(['attendance_day', ...List.filled(1240, 'customer')], last: false);
    await pump(t, p, lang: 'en');
    expect(find.text('29%'), findsOneWidget);
    expect(find.text('Loading Customers: 1,240'), findsOneWidget);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.bySemanticsLabel('29%. Loading Customers: 1,240'), findsOneWidget);
    await pump(t, p.add(const [], last: true), lang: 'en');
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/permissions/permission_service.dart';
import 'package:staff_app/app/shell.dart' show branchFlex, trailingFlex;
import 'package:staff_app/features/today/src/collected_summary.dart';
import 'package:staff_app/features/today/src/today_screen.dart' show CollectedTiles;
import 'package:staff_app/l10n/app_localizations.dart';

typedef Dep = ({DateTime at, int amountPoisha, String status, String syncState});

Dep dep(String iso, int amount, {String status = 'submitted', String sync = 'synced'}) => (at: DateTime.parse(iso), amountPoisha: amount, status: status, syncState: sync);

/// Owner request 2026-12-05: Home "Collected today" shows collected, deposited and cash in hand (2026-12-09: in the
/// opened Collected today tab, two by two);
/// the branch bar gives the name 3/5 of the row.
void main() {
  group('deposited today', () {
    test('sums today\'s deposits in Dhaka time, across the 18:00 UTC midnight', () {
      final sum = depositedTodayPoisha([
        dep('2026-12-05T17:59:00Z', 100000), // 23:59 Dhaka on the 5th
        dep('2026-12-05T18:01:00Z', 40000), // 00:01 Dhaka on the 6th
        dep('2026-12-05T03:00:00Z', 25000),
      ], '2026-12-05');
      expect(sum, 125000);
    });

    test('a failed, rejected or deleted deposit is not money handed in; one waiting to send is', () {
      final sum = depositedTodayPoisha([
        dep('2026-12-05T04:00:00Z', 1000, sync: 'failed'),
        dep('2026-12-05T04:00:00Z', 2000, status: 'rejected'),
        dep('2026-12-05T04:00:00Z', 4000, status: 'deleted'),
        dep('2026-12-05T04:00:00Z', 8000, sync: 'queued', status: 'pending'),
      ], '2026-12-05');
      expect(sum, 8000);
    });

    test('nothing deposited is 0', () => expect(depositedTodayPoisha(const [], '2026-12-05'), 0));
  });

  test('CollectedSummary total is cash plus non-cash', () {
    expect(const CollectedSummary(cash: 300, nonCash: 200, count: 3).total, 500);
  });

  test('direct phone change is its own permission key; staff keep add and ask through a request', () {
    expect(Perm.customerPhoneChange, 'customer.phone.change');
    expect(Perm.all, contains(Perm.customerPhoneChange));
    expect(Perm.customerPhoneChange, isNot(Perm.customerPhoneManage));
  });

  test('branch bar: name 3/5, icons 2/5', () {
    expect([branchFlex, trailingFlex], [3, 2]);
  });

  Future<void> pump(WidgetTester tester, Widget w, {Locale locale = const Locale('en')}) => tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(data: const MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(1.3)), child: Scaffold(body: w)),
        ),
      ));

  testWidgets('tiles show cash, mobile, deposited and in hand, each at least 48 dp high (en, font scale 1.3)', (tester) async {
    await pump(tester, const CollectedTiles(cash: 500000, nonCash: 120000, deposited: 300000, inHand: 200000));
    for (final k in ['collected-cash', 'collected-noncash', 'collected-deposited', 'collected-inhand']) {
      expect(find.byKey(Key(k)), findsOneWidget);
      expect(tester.getSize(find.byKey(Key(k))).height, greaterThanOrEqualTo(48));
    }
    expect(find.text('Deposited today'), findsOneWidget);
    expect(find.text('Cash in hand'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without the cash module only collected tiles show; Bangla labels', (tester) async {
    await pump(tester, const CollectedTiles(cash: 1, nonCash: 2), locale: const Locale('bn'));
    expect(find.byKey(const Key('collected-cash')), findsOneWidget);
    expect(find.byKey(const Key('collected-deposited')), findsNothing);
    expect(find.byKey(const Key('collected-inhand')), findsNothing);
  });

  testWidgets('tiles sit two by two, equal in size, figures on one line (bn, font scale 1.3)', (tester) async {
    await pump(tester, const CollectedTiles(cash: 12500000, nonCash: 120000, deposited: 300000, inHand: 12320000), locale: const Locale('bn'));
    final r = [for (final k in ['collected-cash', 'collected-noncash', 'collected-deposited', 'collected-inhand']) tester.getRect(find.byKey(Key(k)))];
    expect(r[0].top, r[1].top);
    expect(r[2].top, r[3].top);
    expect(r[2].top, greaterThan(r[0].bottom));
    expect(r[0].width, moreOrLessEquals(r[1].width, epsilon: 0.5));
    expect(r[0].height, moreOrLessEquals(r[1].height, epsilon: 0.5));
    expect(tester.takeException(), isNull);
  });
}

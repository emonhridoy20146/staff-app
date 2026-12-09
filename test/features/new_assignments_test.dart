import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/db/colleague_activity.dart' show saveUserId;
import 'package:staff_app/core/ui/common.dart' show InfoBanner;
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/customers/src/new_assignments.dart';
import 'package:staff_app/l10n/app_localizations.dart';

/// FR-ASG-006 / FR-M-104: the phone notes when a customer becomes mine, Home lists the last 7 days, a
/// `customer.assigned` tap opens the right screen.
void main() {
  const me = 'u-me';
  final now = DateTime.utc(2026, 12, 9, 10);
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await saveUserId(db, me);
  });
  tearDown(() => db.close());

  Future<CustomerRow> row(String id, String? assignee) async {
    await db.into(db.customers).insertOnConflictUpdate(CustomersCompanion.insert(serverId: id, code: id, nameBn: id, assigneeId: Value(assignee)));
    return (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingle();
  }

  Future<Map<String, String>> noted() async => {for (final r in await db.select(db.kvSettings).get()) if (r.key.startsWith('assigned_to_me/')) r.key: r.valueJson};

  Future<void> bootstrapDone() => db.into(db.syncMeta).insertOnConflictUpdate(SyncMetaCompanion.insert(bootstrapDone: const Value(true)));

  group('noteAssignment', () {
    test('a customer that becomes mine is noted, one that was already mine or goes to a colleague is not', () async {
      await bootstrapDone();
      await noteAssignment(db, customerId: 'a', existing: await row('a', 'other'), after: me);
      await noteAssignment(db, customerId: 'b', existing: await row('b', me), after: me);
      await noteAssignment(db, customerId: 'c', existing: await row('c', me), after: 'other');
      await noteAssignment(db, customerId: 'd', existing: await row('d', 'x'), after: null);
      expect((await noted()).keys, ['assigned_to_me/a']);
    });

    test('unassigned to me counts; a new row after the first download counts', () async {
      await bootstrapDone();
      await noteAssignment(db, customerId: 'a', existing: await row('a', null), after: me);
      await noteAssignment(db, customerId: 'n', existing: null, after: me);
      expect((await noted()).keys.toSet(), {'assigned_to_me/a', 'assigned_to_me/n'});
    });

    test('the first download (bootstrap) is not an assignment', () async {
      await noteAssignment(db, customerId: 'n', existing: null, after: me);
      expect(await noted(), isEmpty);
    });

    test('nothing is noted before the user id is saved', () async {
      await db.kvDelete('my_user_id');
      await bootstrapDone();
      await noteAssignment(db, customerId: 'a', existing: await row('a', 'other'), after: me);
      expect(await noted(), isEmpty);
    });
  });

  group('newlyAssignedOf', () {
    test('only mine, only within 7 days, newest first; a customer taken away drops out', () async {
      final a = Customer(await row('a', me));
      final b = Customer(await row('b', me));
      final old = Customer(await row('old', me));
      final away = Customer(await row('away', 'other'));
      final never = Customer(await row('never', me));
      final since = {
        'a': now.subtract(const Duration(days: 1)),
        'b': now.subtract(const Duration(days: 6, hours: 23)),
        'old': now.subtract(const Duration(days: 8)),
        'away': now.subtract(const Duration(hours: 1)),
      };
      final r = newlyAssignedOf([old, a, away, never, b], since, me: me, now: now);
      expect([for (final c in r) c.id], ['a', 'b']);
      expect(newlyAssignedOf([a], since, me: null, now: now), isEmpty);
    });
  });

  group('notification tap', () {
    test('one customer opens it, several open my list, other types open nothing', () {
      expect(customerAssignedRoute({'type': 'customer.assigned', 'count': '1', 'customerIds': 'c1'}), '/customers/c1');
      expect(customerAssignedRoute({'type': 'customer.assigned', 'count': '3', 'customerIds': 'c1,c2,c3'}), newAssignmentsRoute);
      expect(customerAssignedRoute({'type': 'customer.assigned', 'count': '30', 'customerIds': 'c1'}), newAssignmentsRoute);
      expect(customerAssignedRoute({'type': 'customer.assigned'}), newAssignmentsRoute);
      expect(customerAssignedRoute({'type': 'task.assigned'}), isNull);
    });
  });

  Future<void> pump(WidgetTester t, int count, Locale locale, {bool dark = false, VoidCallback? onTap}) => t.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: locale,
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(data: const MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(1.3)), child: Scaffold(body: NewAssignmentsBanner(count: count, countText: locale.languageCode == 'bn' ? '১২' : '$count', onTap: onTap))),
        ),
      ));

  group('Home line', () {
    testWidgets('en, light, font scale 1.3: the count, compact, a 48 dp target', (t) async {
      var taps = 0;
      await pump(t, 3, const Locale('en'), onTap: () => taps++);
      expect(find.text('New assignments in the last 7 days: 3'), findsOneWidget);
      final h = t.getSize(find.byKey(const Key('new-assignments'))).height;
      expect(h, greaterThanOrEqualTo(48));
      expect(h, lessThan(100));
      await t.tap(find.byKey(const Key('new-assignments')));
      expect(taps, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('bn, dark: Bangla digits and text', (t) async {
      await pump(t, 12, const Locale('bn'), dark: true);
      expect(find.textContaining('নতুন দায়িত্ব'), findsOneWidget);
      expect(find.textContaining('১২'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('hidden at zero', (t) async {
      await pump(t, 0, const Locale('en'));
      expect(find.byKey(const Key('new-assignments')), findsNothing);
      expect(find.byType(InfoBanner), findsNothing);
    });
  });
}

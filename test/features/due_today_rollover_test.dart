import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/theme/status_colors.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/today/today.dart';

/// FR-M-162 (production bug 2026-12-16): the "due today" badge is the server's view on the day the row was pulled.
/// The delta pull only sends rows that changed, so after midnight most rows keep yesterday's badge: a customer whose
/// installment falls due today stayed off the due list until someone opened the customer (which re-reads the row).
/// Due today and overdue now follow the row's `nextDueDate` and today's Dhaka date.
void main() {
  const yesterday = '2026-12-15';
  const today = '2026-12-16';
  const tomorrow = '2026-12-17';
  const me = 'u-me';
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<Customer> c(String id, {String? next, bool badge = false, int days = 0, int owed = 100000}) async {
    await db.into(db.customers).insert(CustomersCompanion.insert(
          serverId: id,
          code: id,
          nameBn: id,
          assigneeId: const Value(me),
          nextDueDate: Value(next),
          dueToday: Value(badge),
          daysOverdue: Value(days),
          overdue: Value(days > 0),
          totalOutstandingPoisha: Value(owed),
        ));
    return Customer(await (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingle());
  }

  List<String> ids(List<Customer> l) => [for (final x in l) x.id];

  test('a row pulled yesterday whose next installment falls due today is due today, without a new pull', () async {
    // Pulled yesterday: next due today, so the server said "current" (no due_today badge).
    final a = await c('a', next: today);
    final p = prioritize([a], today, myUserId: me);
    expect(ids(p.due), ['a']);
    expect(a.badges(today), contains(AppStatus.dueToday));
    expect(a.primaryStatus(today), AppStatus.dueToday);
    expect(matchesFilter(a, CustomerFilter.dueToday, today: today), isTrue);
  });

  test("yesterday's due-today row is not due today any more; unpaid, it is overdue", () async {
    final b = await c('b', next: yesterday, badge: true);
    final p = prioritize([b], today, myUserId: me);
    expect(p.due, isEmpty);
    expect(ids(p.overdue), ['b']);
    expect(b.daysOverdueOn(today), 1);
    expect(matchesFilter(b, CustomerFilter.overdue, today: today), isTrue);
    expect(b.badges(today), isNot(contains(AppStatus.dueToday)));
  });

  test('upcoming, paid-up and older rows without nextDueDate keep what the server said', () async {
    final up = await c('up', next: tomorrow);
    final paid = await c('paid', next: today, owed: 0);
    final legacy = await c('legacy', badge: true);
    final late = await c('late', next: tomorrow, days: 12);
    final p = prioritize([up, paid, legacy, late], today, myUserId: me);
    expect(ids(p.due), ['legacy']);
    expect(ids(p.overdue), ['late']);
    expect(late.daysOverdueOn(today), 12);
  });

  test('Home counts follow the same rule (Dhaka date of the clock, not the pull)', () async {
    final all = [await c('a', next: today), await c('b', next: yesterday, badge: true), await c('u', next: tomorrow)];
    final w = homeWorkOf(all, today, scopeUserId: me, doneIds: const {});
    expect(w.count(HomeFilter.due), 1);
    expect(w.count(HomeFilter.overdue), 1);
  });
}

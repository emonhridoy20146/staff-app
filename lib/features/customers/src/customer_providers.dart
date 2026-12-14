import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/db/app_database.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/providers.dart';
import '../../attendance/attendance.dart';
import '../../auth/auth.dart';
import 'data/customer_repository.dart';
import 'domain/returned_plan.dart';
import 'domain/customer.dart';
import 'domain/month_people.dart';
import 'domain/promise_cycle.dart';
import 'domain/work_marks.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) => CustomerRepository(ref.watch(databaseProvider)));

/// Where the phone is, for distances (sorting, Today, map). Only shown on this phone, never stored or sent. Before
/// 0.12.4 it was read once from the last known position, which Android often does not have, so Today showed no
/// distance (FR-M-005).
///
/// FR-M-143 (ADR-M66, CLAUDE.md §2.6): only while location may be read ([locationAllowedNowProvider]: on duty, a
/// break only with `location.trackDuringBreak`). Off duty, and for a user who gives no attendance, nothing is read
/// and the lists show no distance with a hint ([DistanceOffDutyHint]); everything else works as before. On duty the
/// phone's last known position stands in only when it is recent ([isRecentFixNow], server-corrected clock), then a
/// fresh foreground fix, then again every [fixRefresh].
final currentFixProvider = StreamProvider<GeoFix?>((ref) {
  if (!ref.watch(locationAllowedNowProvider)) return Stream.value(null);
  final engine = ref.watch(locationEngineProvider);
  final clock = ref.watch(clockProvider);
  final out = StreamController<GeoFix?>();
  Timer? timer;
  var alive = true;
  Future<void> fresh() async {
    final now = await engine.currentFix(timeout: const Duration(seconds: 15));
    if (alive && now != null) out.add(now);
  }

  ref.onDispose(() {
    alive = false;
    timer?.cancel();
    out.close();
  });
  engine.lastKnown().then((f) {
    if (!alive) return;
    // An old last known position put the distances where the phone was hours ago (audit L2).
    out.add(f != null && isRecentFixNow(f.fixAt, clock) ? f : null);
    fresh();
    timer = Timer.periodic(fixRefresh, (_) => fresh());
  });
  return out.stream;
});

/// FR-M-143: whether the lists can show distances now (the same rule as [currentFixProvider]).
final distancesAllowedProvider = Provider<bool>((ref) => ref.watch(locationAllowedNowProvider));

/// Owner 2026-11-23: a new fix re-sorts the near-me lists, which looked like the page reloading; at most every
/// 15 minutes. Opening a list or pulling it down still reads a fresh position.
const fixRefresh = Duration(minutes: 15);

/// Business date "today" in Dhaka, server-corrected; changes at Dhaka midnight ([businessDateProvider]).
final todayProvider = Provider<String>((ref) => ref.watch(businessDateProvider));

/// The signed-in user's id (whose customers are "mine").
final myCustomerUserIdProvider = Provider<String?>((ref) => ref.watch(sessionProvider.select((s) => s.user?.id)));

/// Whose work Home lists (FR-M-082): a field staff member works their own and unassigned customers, so this
/// is their id; a branch manager, area manager, viewer or super admin sees every customer of the branches the
/// server gave them, so it is null (everyone in view). The branch picked in the top bar narrows both.
final homeScopeUserIdProvider = Provider<String?>((ref) {
  final user = ref.watch(sessionProvider.select((s) => s.user));
  return user == null || user.role == 'field_staff' ? user?.id : null;
});

/// The customers on the phone as stored, without distances: one database query that stays open.
final _storedCustomersProvider = StreamProvider<List<Customer>>((ref) => ref.watch(customerRepositoryProvider).watchAll());

/// UX audit 2026-12-13: a new position used to close and reopen the whole customer query (and rebuild every list
/// from it); now only the distances are worked out again from the open query's last answer.
final allCustomersProvider = StreamProvider<List<Customer>>((ref) async* {
  final stored = ref.watch(_storedCustomersProvider);
  final fix = ref.watch(currentFixProvider).value;
  if (stored.hasError && !stored.hasValue) throw stored.error!;
  if (stored.value case final l?) yield withDistances(l, fix);
});

final customerProvider = StreamProvider.family<Customer?, String>((ref, id) {
  final fix = ref.watch(currentFixProvider).value;
  return ref.watch(customerRepositoryProvider).watchOne(id).map((c) {
    if (c == null || fix == null || !c.hasPin) return c;
    return c.withDistance(distanceMeters(fix.lat, fix.lng, c.row.lat!, c.row.lng!));
  });
});

final customerPlansProvider = StreamProvider.family<List<PlanWithSchedule>, String>(
  (ref, id) => ref.watch(customerRepositoryProvider).watchPlans(id),
);

/// The customer's invoices returned in the ERP (FR-M-085): shown in their own section, never counted.
final customerReturnedPlansProvider = StreamProvider.family<List<ReturnedPlan>, String>(
  (ref, id) => ref.watch(customerRepositoryProvider).watchReturnedPlans(id),
);

/// Plans (invoices) of a customer that already have an ERP payment today (OD-27).
final plansPaidTodayProvider = StreamProvider.family<Set<String>, String>(
  (ref, id) => ref.watch(customerRepositoryProvider).watchPlansPaidOn(id, ref.watch(todayProvider)),
);

final customerPaymentsProvider = StreamProvider.family<List<ErpPaymentRow>, String>(
  (ref, id) => ref.watch(customerRepositoryProvider).watchPayments(id),
);

/// ERP money per customer this month, for the work marks (FR-M-038).
final paidThisMonthProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(customerRepositoryProvider).watchPaidThisMonth(ref.watch(todayProvider)),
);

/// Invoices of the customers in view (the branch picked in the top bar, or all my
/// branches), for the list header (FR-M-052): all, and those with a balance.
final branchInvoiceTotalsProvider = Provider<({int total, int open})>((ref) {
  final customers = ref.watch(branchCustomersProvider).value ?? const <Customer>[];
  final plans = ref.watch(_planSummariesProvider).value ?? const [];
  return invoiceTotals(plans, {for (final c in customers) c.id});
});

final _planSummariesProvider = StreamProvider<List<({String customerId, String status, int outstandingPoisha, String kind})>>(
  (ref) => ref.watch(customerRepositoryProvider).watchPlanSummaries(),
);

/// The four work marks of one customer: visited, money, promise, map pin.
WorkMarks workMarksFor(WidgetRef ref, Customer c) => workMarksOf(
      today: ref.watch(todayProvider),
      lastVisitAt: c.row.lastVisitAt,
      erpPaidThisMonthPoisha: ref.watch(paidThisMonthProvider.select((m) => m.value?[c.id] ?? 0)),
      pendingFieldPoisha: c.row.pendingFieldPoisha,
      hasOpenPromise: c.row.openPromiseDate != null,
      hasPin: c.hasPin,
      cycle: c.promiseCycle,
    );

final customerSearchProvider = StateProvider<String>((ref) => '');
final customerFilterProvider = StateProvider<CustomerFilter>((ref) => CustomerFilter.all);

/// The invoice-type chip picked on the list (FR-M-066): null = either kind. ANDs with [customerFilterProvider].
final customerKindFilterProvider = StateProvider<InvoiceKind?>((ref) => null);

/// The signed-in user's name in the app language, for "who did it" lines about the user's own work.
final myDisplayNameProvider = Provider<String?>((ref) {
  final lang = ref.watch(languageCodeProvider);
  return ref.watch(sessionProvider.select((s) => s.user?.name.of(lang)));
});

/// Who took each customer's open promise (FR-M-067): {customerId: name}; a customer whose maker is unknown is absent.
final promiseMakersProvider = StreamProvider<Map<String, String>>(
  (ref) => ref.watch(customerRepositoryProvider).watchPromiseMakers(myName: ref.watch(myDisplayNameProvider)),
);

/// Who did this month's visit, payments and promise on one customer (FR-M-068).
final monthPeopleProvider = StreamProvider.family<MonthPeople, String>(
  (ref, id) => ref.watch(customerRepositoryProvider).watchMonthPeople(
        id,
        today: ref.watch(todayProvider),
        myName: ref.watch(myDisplayNameProvider),
        myUserId: ref.watch(myCustomerUserIdProvider),
      ),
);
final customerSortProvider = StateProvider<CustomerSort>((ref) => CustomerSort.daysOverdue);

final filteredCustomersProvider = Provider<AsyncValue<List<Customer>>>((ref) {
  final all = ref.watch(branchCustomersProvider);
  final today = ref.watch(todayProvider);
  return all.whenData(
    (l) => applyQuery(
      l,
      today: today,
      search: ref.watch(customerSearchProvider),
      filter: ref.watch(customerFilterProvider),
      kind: ref.watch(customerKindFilterProvider),
      sort: ref.watch(customerSortProvider),
      myUserId: ref.watch(myCustomerUserIdProvider),
      paidThisMonth: ref.watch(paidThisMonthProvider).value ?? const {},
    ),
  );
});

/// The phone holds customers of more than one branch: rows then show the branch.
final multiBranchProvider = Provider<bool>((ref) {
  final all = ref.watch(allCustomersProvider).value ?? const <Customer>[];
  return all.map((c) => c.branchId).whereType<String>().toSet().length > 1;
});

/// null = all branches (no filter).
final selectedBranchIdProvider = StateProvider<String?>((ref) => null);

/// The customers the user is looking at: those of the branch picked in the
/// top bar, or everyone (FR-M-045). The list, Today, the map and the
/// collect picker all read this, so a branch switch changes them together.
final branchCustomersProvider = Provider<AsyncValue<List<Customer>>>(
  (ref) {
    final branch = ref.watch(selectedBranchIdProvider);
    return ref.watch(allCustomersProvider).whenData((l) => inBranch(l, branch));
  },
);

/// Distinct branches from the customer list: {id: name}.
final branchListProvider = Provider<Map<String, String>>((ref) {
  final all = ref.watch(allCustomersProvider).value ?? const <Customer>[];
  final lang = ref.watch(languageCodeProvider);
  final map = <String, String>{};
  for (final c in all) {
    final bid = c.branchId;
    if (bid != null && !map.containsKey(bid)) {
      map[bid] = c.branchName(lang) ?? bid;
    }
  }
  return map;
});

final todayPrioritiesProvider = Provider<AsyncValue<TodayPriorities>>((ref) {
  final today = ref.watch(todayProvider);
  final me = ref.watch(homeScopeUserIdProvider);
  return ref.watch(branchCustomersProvider).whenData((l) => prioritize(l, today, myUserId: me));
});

/// The customers whose promises are the user's work (FR-M-086): those of the branch picked in the top bar, in
/// Home's scope (a field staff member's own and unassigned customers; everyone in view for an office user). Home,
/// the Promise screen and the quick-action badge read this one list, so their numbers never disagree.
final promiseScopeCustomersProvider = Provider<AsyncValue<List<Customer>>>((ref) {
  final scope = ref.watch(homeScopeUserIdProvider);
  return ref.watch(branchCustomersProvider).whenData((l) => [for (final c in l) if (!c.isOthers(scope)) c]);
});

/// The broken list (FR-M-086, owner rule 2026-11-30): customers whose latest promise was broken (nothing paid) or
/// partly kept and who have not paid since, any month, newest break first. From the phone's own database, offline.
/// Owner request 2026-12-03: every customer of the branch the phone holds, not only the user's own (each row says
/// who made the promise), so a colleague's broken promise is followed up too.
final brokenPromiseCustomersProvider = Provider<AsyncValue<List<Customer>>>(
  (ref) => ref.watch(branchCustomersProvider).whenData((l) => brokenListOf(l, (c) => c.promiseCycle, nameOf: (c) => c.row.nameBn)),
);

/// How many customers are in the broken list (Promise button badge, Home summary).
final brokenPromiseCountProvider = Provider<int>((ref) => ref.watch(brokenPromiseCustomersProvider).value?.length ?? 0);

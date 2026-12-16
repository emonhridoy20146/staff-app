import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feature/feature_manifest.dart';
import '../../../core/permissions/permission_service.dart';
import '../../auth/auth.dart';
import '../../customers/customers.dart';

/// The filters of the Home work list (FR-M-082). The first four are the list itself: All and its three
/// sections, in priority order, each customer in its first group only. The last two are lenses across the same
/// customers and may overlap the others.
enum HomeFilter { all, promised, due, overdue, badTag, brokenPromise }

/// What Home lists for the customers in view. One object for the summary card's counts, the filter chips and
/// the sections, so their numbers can never disagree.
class HomeWork {
  const HomeWork({required this.priorities, required this.badTag, required this.brokenPromise, this.handled = const TodayPriorities(promised: [], due: [], overdue: [])});
  static const empty = HomeWork(priorities: TodayPriorities(promised: [], due: [], overdue: []), badTag: [], brokenPromise: []);

  /// Promised today, due today, overdue: disjoint, nearest first (FR-M-005). Without the customers already
  /// handled today ([done]), so every count says what is left.
  final TodayPriorities priorities;

  /// UX audit item 1 (FR-M-145, ADR-M68): customers of the three groups that were already handled today on this
  /// phone (a collection, visit or promise saved today, sent or not), kept by the group they came from. Listed
  /// under a folded "হয়ে গেছে (N)", one tap away, with every action of a work row. A local fact only: no ERP
  /// figure changes.
  final TodayPriorities handled;

  /// The handled customers a filter folds away: all of them under All, a group's own under that group, none under
  /// a lens.
  List<Customer> doneOf(HomeFilter f) => switch (f) {
        HomeFilter.all => [...handled.promised, ...handled.due, ...handled.overdue],
        HomeFilter.promised => handled.promised,
        HomeFilter.due => handled.due,
        HomeFilter.overdue => handled.overdue,
        HomeFilter.badTag || HomeFilter.brokenPromise => const [],
      };

  /// Every customer with a bad mark (FR-M-081), nearest first.
  final List<Customer> badTag;

  /// Every customer in the broken list (FR-M-086, owner rule 2026-11-30): the latest promise broken or partly kept
  /// and not paid since, any month; nearest first like the other lenses. The same customers as the Promise
  /// screen's "ভাঙা" tab and the Promise button's badge.
  final List<Customer> brokenPromise;

  List<Customer> listOf(HomeFilter f) => switch (f) {
        HomeFilter.all => [...priorities.promised, ...priorities.due, ...priorities.overdue],
        HomeFilter.promised => priorities.promised,
        HomeFilter.due => priorities.due,
        HomeFilter.overdue => priorities.overdue,
        HomeFilter.badTag => badTag,
        HomeFilter.brokenPromise => brokenPromise,
      };

  /// The number on a chip: exactly how many rows that filter shows.
  int count(HomeFilter f) => f == HomeFilter.all ? priorities.promised.length + priorities.due.length + priorities.overdue.length : listOf(f).length;
}

/// Builds the work of [inView] (the customers of the branch picked in the top bar). [scopeUserId] is whose
/// work it is: a field staff member's id (their own and unassigned customers, never a colleague's) or null for
/// everyone in view (a branch or area user).
///
/// [doneIds]: the customers handled today on this phone (FR-M-145); they leave the three groups for [HomeWork.handled],
/// in the order they had there. The lenses (bad tag, broken promise) stay whole: they are not today's to-do list.
HomeWork homeWorkOf(List<Customer> inView, String today, {required String? scopeUserId, Set<String> doneIds = const {}}) {
  final scope = [for (final c in inView) if (!c.isOthers(scopeUserId)) c];
  int nearest(Customer a, Customer b) {
    final d = (a.distanceM ?? 1 << 30).compareTo(b.distanceM ?? 1 << 30);
    if (d != 0) return d;
    final o = b.daysOverdueOn(today).compareTo(a.daysOverdueOn(today));
    return o != 0 ? o : a.row.nameBn.compareTo(b.row.nameBn);
  }

  final all = prioritize(inView, today, myUserId: scopeUserId);
  List<Customer> open(List<Customer> l) => [for (final c in l) if (!doneIds.contains(c.id)) c];
  List<Customer> handled(List<Customer> l) => [for (final c in l) if (doneIds.contains(c.id)) c];
  return HomeWork(
    priorities: doneIds.isEmpty ? all : TodayPriorities(promised: open(all.promised), due: open(all.due), overdue: open(all.overdue)),
    handled: TodayPriorities(promised: handled(all.promised), due: handled(all.due), overdue: handled(all.overdue)),
    badTag: [for (final c in scope) if (c.badTag != null) c]..sort(nearest),
    brokenPromise: [for (final c in scope) if (c.promiseBroken) c]..sort(nearest),
  );
}

/// How many quick actions Home shows when [available] can be used (FR-M-083): full rows of three only, so
/// 9, 6 or 3; with fewer than three, what there is. What does not fit stays in Me.
int quickGridCount(int available) => available >= 9 ? 9 : (available >= 6 ? 6 : (available >= 3 ? 3 : available));

/// The filter picked last. Kept while the same user stays signed in (a session, not a setting): signing out
/// or another user starts at All again.
class HomeFilterController extends Notifier<HomeFilter> {
  @override
  HomeFilter build() {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    return HomeFilter.all;
  }

  void pick(HomeFilter f) => state = f;
}

final homeFilterProvider = NotifierProvider<HomeFilterController, HomeFilter>(HomeFilterController.new);

/// The filters offered: Broken promise only while promises are on for this user.
final homeFiltersProvider = Provider<List<HomeFilter>>((ref) {
  final a = ref.watch(accessProvider);
  return [
    HomeFilter.all,
    HomeFilter.promised,
    HomeFilter.due,
    HomeFilter.overdue,
    HomeFilter.badTag,
    if (a.flag('module.promises') && a.can(Perm.promiseView)) HomeFilter.brokenPromise,
  ];
});

/// FR-M-147 (UX audit item 3, ADR-M68): the customer for Home's "পরের গ্রাহক" card: of today's open work (promised,
/// due, overdue; not the ones already handled), the nearest with a known distance. Null off duty (no location is
/// read, CLAUDE.md §2.6) and when no open customer has a distance.
Customer? nextCustomerOf(HomeWork w, {required bool onDuty}) {
  if (!onDuty) return null;
  Customer? best;
  for (final c in w.listOf(HomeFilter.all)) {
    final d = c.distanceM;
    if (d != null && (best == null || d < best.distanceM!)) best = c;
  }
  return best;
}

/// One work-log source's customers handled on one business day (FR-M-145), by `manifest name/source id`.
final _handledBySourceProvider = StreamProvider.family<Set<String>, (String source, String date)>((ref, key) {
  for (final m in ref.watch(featureManifestsProvider)) {
    for (final s in m.workLogSources) {
      final watch = s.handledCustomers;
      if (watch != null && '${m.name}/${s.id}' == key.$1) return watch(ref, key.$2);
    }
  }
  return Stream.value(const <String>{});
});

/// The customers handled today on this phone (FR-M-145, UX audit item 1): every work-log source that declares
/// `handledCustomers` (collections, visits, promises), for today's business date. A source still loading or
/// failing hides nothing: its customers stay in their groups. A new business day starts again by itself.
final homeDoneIdsProvider = Provider<Set<String>>((ref) {
  final today = ref.watch(todayProvider);
  return {
    for (final m in ref.watch(featureManifestsProvider))
      for (final s in m.workLogSources)
        if (s.handledCustomers != null) ...?ref.watch(_handledBySourceProvider(('${m.name}/${s.id}', today))).value,
  };
});

/// The Home work list, from the phone's own database (offline): the customers of the picked branch, in the
/// user's scope.
final homeWorkProvider = Provider<AsyncValue<HomeWork>>((ref) {
  final today = ref.watch(todayProvider);
  final scope = ref.watch(homeScopeUserIdProvider);
  final done = ref.watch(homeDoneIdsProvider);
  return ref.watch(branchCustomersProvider).whenData((l) => homeWorkOf(l, today, scopeUserId: scope, doneIds: done));
});

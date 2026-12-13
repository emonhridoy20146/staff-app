import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/back_button.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/money_text.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import '../../customers/customers.dart';
import '../../../core/permissions/permission_service.dart';
import 'promises.dart' show latestMakerLabel, latestOwnerLabel, PromiseFollowUpButton, showPromiseSheet;

/// The tabs of the Promise screen (FR-M-086), in this order.
enum PromiseTab { broken, today, upcoming, all }

/// What each tab lists, from the phone's own database (offline). One object for the tab counts and the lists, so
/// a count is always the number of rows. [scope] is the customers in the user's work scope (Home's), [broken] the
/// broken list (newest break first).
class PromiseLists {
  PromiseLists({required List<Customer> scope, required this.broken, required String today})
      : today = ([for (final c in scope) if (c.promisedOn(today)) c]..sort(_nearest)),
        upcoming = ([
          for (final c in scope)
            if (c.row.openPromiseDate != null && c.row.openPromiseDate!.compareTo(today) > 0) c,
        ]..sort((a, b) {
            final d = a.row.openPromiseDate!.compareTo(b.row.openPromiseDate!);
            return d != 0 ? d : _nearest(a, b);
          })),
        all = ([
          for (final c in scope)
            if (c.promiseCycle.state != PromiseState.none || c.row.openPromiseDate != null) c,
        ]..sort((a, b) {
            final d = _latestMade(b).compareTo(_latestMade(a));
            return d != 0 ? d : a.row.nameBn.compareTo(b.row.nameBn);
          }));

  /// Broken or partly kept, not paid since (any month).
  final List<Customer> broken;

  /// An open promise for today.
  final List<Customer> today;

  /// An open promise for a later day, soonest first.
  final List<Customer> upcoming;

  /// Everyone with a promise (open, broken, partial or resolved), the latest made first.
  final List<Customer> all;

  List<Customer> of(PromiseTab t) => switch (t) {
        PromiseTab.broken => broken,
        PromiseTab.today => today,
        PromiseTab.upcoming => upcoming,
        PromiseTab.all => all,
      };

  static int _nearest(Customer a, Customer b) {
    final d = (a.distanceM ?? 1 << 30).compareTo(b.distanceM ?? 1 << 30);
    return d != 0 ? d : a.row.nameBn.compareTo(b.row.nameBn);
  }

  static String _latestMade(Customer c) => c.promiseCycle.latest?.createdDate ?? c.promiseCycle.latest?.promisedDate ?? c.row.openPromiseDate ?? '';
}

final promiseListsProvider = Provider<AsyncValue<PromiseLists>>((ref) {
  final today = ref.watch(todayProvider);
  final broken = ref.watch(brokenPromiseCustomersProvider).value ?? const <Customer>[];
  return ref.watch(promiseScopeCustomersProvider).whenData((scope) => PromiseLists(scope: scope, broken: broken, today: today));
});

/// The Promise screen (FR-M-086, owner request 2026-11-30), opened from the Home quick action: ভাঙা (broken and
/// partly kept, newest break first, with days since, ×N, who took the promise and paid of promised) · আজ · আসছে ·
/// সব, each with its count. A row opens the customer. Everything from the phone, offline; pull down syncs.
/// Owner request 2026-12-09: the screen carries the promise actions that left Home — "নতুন প্রতিশ্রুতি" (pick a
/// customer, then the promise sheet; a broken customer's new promise is its follow-up) and, on each broken row,
/// "নতুন প্রতিশ্রুতি (ফলো-আপ)".
class PromisesScreen extends ConsumerWidget {
  const PromisesScreen({super.key, this.initialTab = PromiseTab.broken});
  final PromiseTab initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final lists = ref.watch(promiseListsProvider);
    final canCreate = ref.watch(accessProvider).can(Perm.promiseCreate);
    String label(PromiseTab t) => switch (t) {
          PromiseTab.broken => l.promiseTabBroken,
          PromiseTab.today => l.promiseTabToday,
          PromiseTab.upcoming => l.promiseTabUpcoming,
          PromiseTab.all => l.promiseTabAll,
        };
    return DefaultTabController(
      length: PromiseTab.values.length,
      initialIndex: initialTab.index,
      child: Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: Navigator.of(context).canPop() ? const AppBackButton() : null,
          leadingWidth: Sizes.minTarget + Space.s16 + Space.s8,
          title: Text(l.promiseScreenTitle),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              for (final t in PromiseTab.values)
                Tab(
                  key: ValueKey('promise-tab-${t.name}'),
                  height: Sizes.minTarget,
                  child: Semantics(
                    label: l.promiseTabA11y(label(t), f.num(lists.value?.of(t).length ?? 0)),
                    excludeSemantics: true,
                    child: Text('${label(t)} ${f.num(lists.value?.of(t).length ?? 0)}'),
                  ),
                ),
            ],
          ),
        ),
        floatingActionButton: canCreate
            ? FloatingActionButton.extended(
                key: const Key('promise-new'),
                onPressed: () async {
                  final id = await context.push<String>('/promises/new');
                  if (id != null && context.mounted) await showPromiseSheet(context, id);
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(l.promiseNewAction),
              )
            : null,
        body: lists.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          // UX audit 2026-12-13: a way out, not a dead end.
          error: (_, _) => PullToRefresh(
            child: PullableFill(
              child: EmptyState(
                key: const Key('promises-error'),
                icon: Icons.error_outline_rounded,
                title: l.errorGeneric,
                body: l.errorLocalReadBody,
                action: SizedBox(height: 48, child: FilledButton.tonal(onPressed: () => ref.invalidate(promiseListsProvider), child: Text(l.actionRetry))),
              ),
            ),
          ),
          data: (p) => TabBarView(children: [for (final t in PromiseTab.values) _TabList(tab: t, customers: p.of(t), followUp: canCreate && t == PromiseTab.broken)]),
        ),
      ),
    );
  }
}

class _TabList extends StatelessWidget {
  const _TabList({required this.tab, required this.customers, required this.followUp});
  final PromiseTab tab;
  final List<Customer> customers;

  /// The broken tab, for a user who may take promises: each row has its follow-up action (moved from Home).
  final bool followUp;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (customers.isEmpty) {
      return PullToRefresh(
        child: PullableFill(
          child: EmptyState(
            icon: tab == PromiseTab.broken ? Icons.task_alt_rounded : Icons.handshake_outlined,
            title: tab == PromiseTab.broken ? l.promiseBrokenEmpty : l.promiseTabEmpty,
            body: tab == PromiseTab.broken ? l.promiseBrokenEmptyBody : '',
          ),
        ),
      );
    }
    final cs = Theme.of(context).colorScheme;
    return PullToRefresh(
      child: ListView.separated(
        key: ValueKey('promise-list-${tab.name}'),
        physics: const AlwaysScrollableScrollPhysics(),
        // Room under the last row for the "new promise" button.
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s12, Space.screen, Space.s48 + Sizes.primaryButton),
        itemCount: customers.length,
        separatorBuilder: (_, _) => const SizedBox(height: Space.s8),
        itemBuilder: (context, i) => DecoratedBox(
          decoration: BoxDecoration(color: cs.surface, borderRadius: Radii.brXl, border: Border.all(color: cs.outlineVariant)),
          child: ClipRRect(
            borderRadius: Radii.brXl,
            child: Material(
              type: MaterialType.transparency,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                PromiseCustomerRow(key: ValueKey('promise-row-${customers[i].id}'), customer: customers[i]),
                if (followUp)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Space.s8, 0, Space.s8, Space.s4),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: PromiseFollowUpButton(key: ValueKey('promise-follow-up-${customers[i].id}'), customerId: customers[i].id),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// One customer on the Promise screen: name and promised amount, the marker (red "ভেঙেছে ×N · N দিন", amber
/// "আংশিক ৳…/৳…", or the open promise), who took the promise and for which date. A tap opens the customer.
class PromiseCustomerRow extends ConsumerWidget {
  const PromiseCustomerRow({super.key, required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final cy = customer.promiseCycle;
    final latest = cy.latest;
    final amount = latest?.promisedAmountPoisha ?? customer.row.openPromisePoisha;
    final date = latest?.promisedDate ?? customer.row.openPromiseDate;
    // Owner request 2026-12-03: who made it, "আমি" for my own, else "Name · branch code".
    // 1.64.0: from the latest promise's maker (the phone's own open-promise guess could name an older promise).
    final by = latestMakerLabel(l, latest, myId: ref.watch(myCustomerUserIdProvider), customerBranchCode: customer.row.branchCode);
    final owner = latestOwnerLabel(latest);
    final marker = workMarksFor(ref, customer).marker;
    final markText = promiseMarkerText(l, f, customer, marker, ref.watch(todayProvider));
    final resolved = cy.state == PromiseState.resolved ? (cy.resolvedBy == 'kept' ? l.promiseResolvedKept : l.promiseResolvedPaid) : null;
    final details = [
      if (by != null) l.promisedBy(by),
      if (owner != null) l.promiseOwnerIs(owner),
      if (date != null) l.promiseForDate(f.date(date)),
    ].join(' · ');
    return Semantics(
      button: true,
      label: [customer.nameOf(lang), if (amount != null) f.money(amount), ?markText, ?resolved, details].where((x) => x.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: customer.onlyReturned ? null : () => context.push('/customers/${customer.id}'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.minTarget),
          child: Padding(
            padding: const EdgeInsets.all(Space.s16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Expanded(child: Text(customer.nameOf(lang), style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (amount != null) ...[const SizedBox(width: Space.s8), MoneyText(amount, style: AppTheme.tabular(t.titleMedium!))],
              ]),
              if (markText != null) ...[
                const SizedBox(height: Space.s8),
                Align(alignment: AlignmentDirectional.centerStart, child: PromiseMarkerChip(marker: marker, text: markText)),
              ] else if (resolved != null) ...[
                const SizedBox(height: Space.s8),
                Text(resolved, style: t.labelLarge!.copyWith(color: cs.onSurfaceVariant)),
              ],
              if (details.isNotEmpty) ...[
                const SizedBox(height: Space.s4),
                Text(details, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// "নতুন প্রতিশ্রুতি" (owner request 2026-12-09): pick the customer (today's promised, due and overdue first, then the
/// rest of the work scope; search by name, code or phone). It pops with the customer's id; the Promise screen then
/// opens the promise sheet.
/// From the phone's own database, offline.
class PromiseCustomerPicker extends ConsumerStatefulWidget {
  const PromiseCustomerPicker({super.key});
  @override
  ConsumerState<PromiseCustomerPicker> createState() => _PromiseCustomerPickerState();
}

class _PromiseCustomerPickerState extends ConsumerState<PromiseCustomerPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(promiseScopeCustomersProvider).value ?? const <Customer>[];
    final p = prioritize(all, ref.watch(todayProvider), myUserId: ref.watch(myCustomerUserIdProvider));
    final first = {...p.promised, ...p.due, ...p.overdue};
    final ordered = [...first, ...all.where((c) => !first.contains(c))].where((c) => !c.onlyReturned).toList();
    final q = SearchQuery(_q);
    final items = q.isEmpty ? ordered : ordered.where((c) => q.matches(c.row.searchText)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.promisePickCustomer)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
          child: TextField(
            key: const Key('promise-pick-search'),
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(hintText: l.customersSearch, prefixIcon: const Icon(Icons.search_rounded)),
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(indent: 76, height: 1),
            itemBuilder: (_, i) => CustomerTile(
              key: ValueKey('promise-pick-${items[i].id}'),
              customer: items[i],
              // Back on the Promise screen first: the sheet opens over it (see [PromisesScreen]).
              onTap: () => context.pop(items[i].id),
            ),
          ),
        ),
      ]),
    );
  }
}

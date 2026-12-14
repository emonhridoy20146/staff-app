import 'package:flutter/rendering.dart' show RenderShiftedBox, BoxParentData, RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_models.dart' show MyTarget;
import '../../../core/db/app_database.dart' show CollectionRow;
import '../../../core/feature/feature_manifest.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tag_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/sync_progress.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/erp_freshness.dart';
import '../../../core/ui/money_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../attendance/attendance.dart';
import '../../auth/auth.dart';
import '../../cash/cash.dart';
import '../../collections/collections.dart';
import '../../customers/customers.dart';
import '../../visits/visits.dart';
import 'collected_summary.dart';
import 'home_work.dart';

/// How many overdue customers the "All" list shows before "N more".
const todayOverdueLimit = 8;

String greetingFor(AppLocalizations l, int dhakaHour, String name) =>
    dhakaHour < 12 ? l.greetingMorning(name) : (dhakaHour < 17 ? l.greetingAfternoon(name) : l.greetingEvening(name));

/// Today (FR-M-004, FR-M-005). Home v3 (owner request 2026-12-09, FR-M-106): header (greeting, sync; date and ERP
/// age on one line) → Collected today | Attendance tabs → the four work counts → the quick-action grid → alerts →
/// the features' cards → the work list. Before, Home v2 (owner request 2026-11-26, design guide §5.1, `docs/design/home-settings-v2.md`):
/// header (greeting, date, sync) → summary card (today's collection and the three work counts) → duty → what is
/// wrong or waiting (alerts) → the quick-action grid → the features' cards → the work list with its filter
/// chips. A filter shows only that list; All keeps the three sections in priority order. Skeleton rows while
/// loading, a calm card when a list is empty.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final _listKey = GlobalKey(debugLabel: 'today-work-list');
  final _sectionKeys = {for (final f in HomeFilter.values) f: GlobalKey(debugLabel: 'today-section-${f.name}')};

  /// Where the work list (its pinned filter bar) starts in the page, from the last layout: the tail space under the
  /// list is sized from it so any section can be brought up under the filter bar, however short the list is.
  double _listTop = 0;

  /// The folded section is open (kept while Home stays open).
  bool _doneOpen = false;

  /// A count on Home, "N more" and "show all" pick a filter and bring its section up (owner report 2026-12-09):
  /// the section's own header lands right under the pinned filter bar, measured after the frame that built it.
  void _show(HomeFilter f) {
    ref.read(homeFilterProvider.notifier).pick(f);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(f, settle: true));
  }

  /// Scrolls the page so [f]'s section header sits under the filter bar (All: the list title at the top). A second
  /// pass after the scroll corrects for anything that changed size meanwhile (e.g. a card above that loaded late).
  Future<void> _reveal(HomeFilter f, {required bool settle}) async {
    if (!mounted) return;
    final header = _sectionKeys[f]?.currentContext;
    final ctx = f == HomeFilter.all ? _listKey.currentContext : (header ?? _listKey.currentContext);
    final box = ctx?.findRenderObject();
    if (ctx == null || box == null || !box.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    final position = Scrollable.maybeOf(ctx)?.position;
    if (viewport == null || position == null) return;
    // The filter bar stays pinned over the top of the list, so a section header goes just under it.
    final under = ctx == header ? homeFilterBarExtent : 0.0;
    final to = (viewport.getOffsetToReveal(box, 0).offset - under).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((position.pixels - to).abs() < 0.5) return;
    final still = !settle || MediaQuery.disableAnimationsOf(context);
    if (still) {
      position.jumpTo(to);
    } else {
      await position.animateTo(to, duration: Motion.slow, curve: Motion.standard);
    }
    if (settle && mounted) WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(f, settle: false));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final access = ref.watch(accessProvider);
    ref.watch(minuteTickerProvider);
    final work = ref.watch(homeWorkProvider);
    final filters = ref.watch(homeFiltersProvider);
    final picked = ref.watch(homeFilterProvider);
    // A filter that is no longer offered (its module was turned off) falls back to All.
    final filter = filters.contains(picked) ? picked : HomeFilter.all;
    final cards = [
      for (final m in ref.watch(featureManifestsProvider))
        if (access.flag(m.flag))
          for (final c in m.todayCards)
            if (c.permission == null || access.can(c.permission!)) c,
    ]..sort((a, b) => a.order.compareTo(b.order));
    final canCollect = access.flag('module.collections') && access.can(Perm.collectionRecord);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      // Owner request 2026-11-23: no floating Collect button; each row has its own Collect.
      body: RefreshIndicator(
        // FR-M-088: the pull asks the server to read the ERP first and ends with a short result line.
        onRefresh: () => freshPullFromGesture(context, ref),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: _HomeHeader()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, 0),
              sliver: SliverList.list(children: [
                // Owner request 2026-12-09: Collected today and Attendance as two compact tabs, one open at a time.
                const _OverviewPair(),
                if (ref.watch(attendanceShownProvider)) const _Gap(child: DutyOfficeOverStrip()),
                if (work.value case final w?)
                  _Gap(
                    child: _WorkCounts(
                      priorities: w.priorities,
                      doneCount: w.doneOf(HomeFilter.all).length,
                      // FR-M-086: the broken-promise count, while promises are on for this user (its filter is offered).
                      broken: filters.contains(HomeFilter.brokenPromise) ? w.brokenPromise.length : null,
                      onKpi: _show,
                    ),
                  ),
                // Owner request 2026-12-09: the shortcuts come up so two rows show on a 360 x 800 phone without
                // scrolling; what is wrong or waiting follows right under them.
                const _Gap(child: _QuickGrid()),
                for (final c in cards)
                  if (c.alert) _Gap(child: c.builder(context)),
                const _CashWarning(),
                // FR-M-147 (UX audit item 3, ADR-M68): on duty, the nearest customer still to do, right after what is
                // wrong or waiting (alerts stay right under the shortcuts, ADR-M59).
                if (work.value case final w?)
                  if (nextCustomerOf(w, onDuty: ref.watch(attendanceShownProvider) && ref.watch(locationAllowedNowProvider)) case final next?)
                    _Gap(child: _NextCustomer(customer: next, canCollect: canCollect)),
                for (final c in cards)
                  if (!c.alert) _Gap(child: c.builder(context)),
              ]),
            ),
            SliverToBoxAdapter(child: KeyedSubtree(key: _listKey, child: const _WorkListTitle())),
            ...work.when(
              loading: () => [const SliverToBoxAdapter(child: _WorkSkeleton()), const SliverToBoxAdapter(child: SizedBox(height: Space.s48))],
              error: (_, _) => [
                // UX audit 2026-12-13: say what happened and offer a way out, not a dead end.
                SliverToBoxAdapter(
                  child: _CalmCard(
                    child: EmptyState(
                      key: const Key('today-work-error'),
                      icon: Icons.error_outline_rounded,
                      title: l.errorGeneric,
                      body: l.errorLocalReadBody,
                      action: SizedBox(height: 48, child: FilledButton.tonal(onPressed: () => ref.invalidate(homeWorkProvider), child: Text(l.actionRetry))),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: Space.s48)),
              ],
              data: (w) => [
                // Marks where the list starts, for the tail space below.
                SliverLayoutBuilder(builder: (context, c) {
                  _listTop = c.precedingScrollExtent;
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _FilterBarDelegate(background: cs.surfaceContainerLowest, child: _FilterBar(filters: filters, picked: filter, work: w)),
                ),
                ..._list(context, w, filter, canCollect),
                // Space under a short list, so a picked section can still come up under the filter bar (B, owner
                // report 2026-12-09: "Promised today" stopped inside the cards above). Never less than 48 dp.
                SliverLayoutBuilder(builder: (context, c) {
                  final below = c.precedingScrollExtent - _listTop;
                  final fill = c.viewportMainAxisExtent - below;
                  return SliverToBoxAdapter(child: SizedBox(key: const Key('today-tail'), height: fill > Space.s48 ? fill : Space.s48));
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// All: the three sections in priority order, overdue cut at [todayOverdueLimit]. A filter: only that list, whole.
  List<Widget> _list(BuildContext context, HomeWork w, HomeFilter filter, bool canCollect) {
    final l = AppLocalizations.of(context);
    if (filter == HomeFilter.all) {
      final p = w.priorities;
      if (p.isEmpty) {
        return [
          SliverToBoxAdapter(child: _CalmCard(child: EmptyState(icon: Icons.task_alt_rounded, title: l.todayAllDone, body: l.todayAllDoneBody))),
          ..._doneSection(context, w.doneOf(filter), canCollect),
        ];
      }
      return [
        ..._section(context, HomeFilter.promised, p.promised, canCollect),
        ..._section(context, HomeFilter.due, p.due, canCollect),
        ..._section(context, HomeFilter.overdue, p.overdue.take(todayOverdueLimit).toList(), canCollect, total: p.overdue.length),
        if (p.overdue.length > todayOverdueLimit)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
              child: OutlinedButton.icon(
                key: const Key('today-more'),
                onPressed: () => _show(HomeFilter.overdue),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(l.todayMore(ref.read(fmtProvider).num(p.overdue.length - todayOverdueLimit))),
              ),
            ),
          ),
        ..._doneSection(context, w.doneOf(filter), canCollect),
      ];
    }
    final list = w.listOf(filter);
    final done = w.doneOf(filter);
    if (list.isEmpty && done.isNotEmpty) {
      return [
        SliverToBoxAdapter(child: _CalmCard(child: EmptyState(icon: Icons.task_alt_rounded, title: l.todayAllDone, body: l.todayAllDoneBody))),
        ..._doneSection(context, done, canCollect),
      ];
    }
    if (list.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _CalmCard(
            child: EmptyState(
              icon: Icons.inbox_rounded,
              title: l.homeFilterEmpty,
              body: l.homeFilterEmptyBody,
              action: TextButton(key: const Key('home-filter-show-all'), onPressed: () => _show(HomeFilter.all), child: Text(l.homeFilterShowAll)),
            ),
          ),
        ),
      ];
    }
    return [..._section(context, filter, list, canCollect), ..._doneSection(context, done, canCollect)];
  }

  /// FR-M-145 (UX audit item 1, ADR-M68): the customers already handled today, folded under one 48 dp row
  /// "হয়ে গেছে (N)"; one tap opens the same rows as the work list, with every action (Collect, call, open).
  List<Widget> _doneSection(BuildContext context, List<Customer> done, bool canCollect) {
    if (done.isEmpty) return const [];
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final n = ref.read(fmtProvider).num(done.length);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s16, Space.screen, Space.s8),
          child: Semantics(
            button: true,
            expanded: _doneOpen,
            label: l.todayDoneSection(n),
            hint: _doneOpen ? l.todayDoneHide : l.todayDoneShow,
            excludeSemantics: true,
            child: Material(
              color: cs.surfaceContainer,
              borderRadius: Radii.brLg,
              child: InkWell(
                key: const Key('today-done-toggle'),
                borderRadius: Radii.brLg,
                onTap: () => setState(() => _doneOpen = !_doneOpen),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s8),
                    child: Row(children: [
                      Icon(Icons.check_circle_rounded, color: sem.success.fg),
                      const SizedBox(width: Space.s12),
                      Expanded(child: Text(l.todayDoneSection(n), style: t.titleMedium)),
                      Icon(_doneOpen ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: cs.onSurfaceVariant),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      if (_doneOpen)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          sliver: _RowsCard(key: const Key('today-done-rows'), customers: done, canCollect: canCollect),
        ),
    ];
  }

  List<Widget> _section(BuildContext context, HomeFilter group, List<Customer> list, bool canCollect, {int? total}) {
    if (list.isEmpty) return const [];
    final look = _lookOf(context, group);
    return [
      SliverToBoxAdapter(child: KeyedSubtree(key: _sectionKeys[group], child: _ToneHeader(key: ValueKey('today-section-${group.name}'), title: look.title, icon: look.icon, count: total ?? list.length, style: look.style))),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Space.screen),
        sliver: _RowsCard(customers: list, canCollect: canCollect),
      ),
    ];
  }
}

/// How one list of the work list looks: its chip word, its section title, its icon and tone.
typedef _Look = ({String chip, String title, IconData icon, StatusStyle style});

_Look _lookOf(BuildContext context, HomeFilter f) {
  final l = AppLocalizations.of(context);
  final cs = Theme.of(context).colorScheme;
  final st = context.statusColors;
  return switch (f) {
    HomeFilter.all => (chip: l.filterAll, title: l.homeWorkListTitle, icon: Icons.checklist_rounded, style: StatusStyle(fg: cs.onSurfaceVariant, bg: cs.surfaceContainerHigh)),
    HomeFilter.promised => (chip: l.todayPromisedSection, title: l.todayPromisedSection, icon: Icons.handshake_rounded, style: st.of(AppStatus.promised)),
    HomeFilter.due => (chip: l.todayDueSection, title: l.todayDueSection, icon: Icons.event_available_rounded, style: st.of(AppStatus.dueToday)),
    HomeFilter.overdue => (chip: l.filterOverdue, title: l.todayOverdueSection, icon: Icons.near_me_rounded, style: st.of(AppStatus.overdue)),
    HomeFilter.badTag => (chip: l.tagKindOther, title: l.tagKindOther, icon: Icons.flag_rounded, style: context.tagColors.of(TagKind.other)),
    HomeFilter.brokenPromise => (chip: l.homeFilterBroken, title: l.homeFilterBroken, icon: Icons.heart_broken_rounded, style: context.semanticColors.danger),
  };
}

/// The filter chips (FR-M-082): one choice, each with the number of rows it shows; the two lenses sit after a
/// divider. Scrolls sideways; every chip is a 48 dp target.
class _FilterBar extends ConsumerStatefulWidget {
  const _FilterBar({required this.filters, required this.picked, required this.work});
  final List<HomeFilter> filters;
  final HomeFilter picked;
  final HomeWork work;

  @override
  ConsumerState<_FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<_FilterBar> {
  final _scroll = ScrollController();
  final _chipKeys = {for (final x in HomeFilter.values) x: GlobalKey(debugLabel: 'home-filter-${x.name}')};

  @override
  void initState() {
    super.initState();
    _reveal(animate: false);
  }

  @override
  void didUpdateWidget(_FilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.picked != widget.picked) _reveal(animate: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The picked chip is always in sight: a count in the summary card, "N more" or the choice kept for the
  /// session can pick one that sits past the edge. Only the chip row moves, never the page.
  void _reveal({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final chip = _chipKeys[widget.picked]?.currentContext?.findRenderObject();
      if (chip == null) return;
      final still = !animate || MediaQuery.disableAnimationsOf(context);
      _scroll.position.ensureVisible(chip, alignment: 0.5, duration: still ? Duration.zero : Motion.fast, curve: Motion.standard);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final filters = widget.filters, picked = widget.picked, work = widget.work;
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).homeFiltersA11y,
      // A Row, not a lazy list: there are at most six chips, and TalkBack must reach the ones past the edge.
      child: SingleChildScrollView(
        key: const Key('home-filters'),
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.screen, vertical: Space.s4),
        child: Row(children: [
          for (final x in filters) ...[
            if (x == HomeFilter.badTag)
              Padding(
                padding: const EdgeInsets.only(right: Space.s8),
                child: VerticalDivider(width: Space.s8, indent: Space.s8, endIndent: Space.s8, color: cs.outlineVariant),
              ),
            Padding(
              key: _chipKeys[x],
              padding: const EdgeInsets.only(right: Space.s8),
              child: Builder(builder: (context) {
                final look = _lookOf(context, x);
                final on = x == picked;
                return FilterChip(
                  key: ValueKey('home-filter-${x.name}'),
                  selected: on,
                  showCheckmark: false,
                  avatar: Icon(look.icon, size: 18, color: on ? cs.onPrimaryContainer : look.style.fg),
                  label: Text.rich(TextSpan(children: [
                    TextSpan(text: look.chip),
                    TextSpan(text: '  ${f.num(work.count(x))}', style: AppTheme.tabular(t.labelMedium!).copyWith(fontWeight: FontWeight.w700)),
                  ])),
                  onSelected: (_) => ref.read(homeFilterProvider.notifier).pick(x),
                );
              }),
            ),
          ],
        ]),
      ),
    );
  }
}

/// The height of the pinned filter bar: a 48 dp chip and its padding.
const homeFilterBarExtent = Sizes.minTarget + Space.s8;

/// Keeps the filter chips under the top bar while the list scrolls; a hairline shows once rows pass under it.
class _FilterBarDelegate extends SliverPersistentHeaderDelegate {
  _FilterBarDelegate({required this.background, required this.child});
  final Color background;
  final Widget child;

  static const _height = homeFilterBarExtent;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Material(
        color: background,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: overlapsContent ? Theme.of(context).colorScheme.outlineVariant : Colors.transparent))),
          child: child,
        ),
      );

  @override
  bool shouldRebuild(_FilterBarDelegate oldDelegate) => oldDelegate.child != child || oldDelegate.background != background;
}

/// The rows of one list in the Home card style, built lazily: a filter can hold hundreds of customers and
/// only the rows on screen exist.
class _RowsCard extends StatelessWidget {
  const _RowsCard({super.key, required this.customers, required this.canCollect});
  final List<Customer> customers;
  final bool canCollect;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const r = Radius.circular(Radii.xl);
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: Radii.brXl,
        border: Border.all(color: cs.outlineVariant),
        boxShadow: Shadows.of(Theme.of(context).brightness, Shadows.sm),
      ),
      sliver: SliverList.separated(
        itemCount: customers.length,
        // Two frames in a row are already apart: a line between them would be one line too many.
        separatorBuilder: (_, i) => customers[i].badTag != null && customers[i + 1].badTag != null
            ? const SizedBox.shrink()
            : const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
        itemBuilder: (context, i) {
          final c = customers[i];
          final row = Material(
            type: MaterialType.transparency,
            child: CustomerWorkRow(
              key: ValueKey('home-row-${c.id}'),
              customer: c,
              onTap: () => context.push('/customers/${c.id}'),
              action: canCollect ? _QuickCollect(customerId: c.id) : null,
            ),
          );
          final first = i == 0, last = i == customers.length - 1;
          // The ripple of the first and last row follows the card's corners.
          return first || last ? ClipRRect(borderRadius: BorderRadius.vertical(top: first ? r : Radius.zero, bottom: last ? r : Radius.zero), child: row) : row;
        },
      ),
    );
  }
}

/// Greeting and sync state, then one quiet line with the date and when the office last read the ERP (owner request
/// 2026-12-09: the ERP age moved onto the date line so the overview sits higher). The greeting may wrap at large
/// text sizes instead of being cut; on the date line the ERP age gives way first (ends in "…").
class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final user = ref.watch(sessionProvider).user;
    ref.watch(minuteTickerProvider); // the ERP line's age moves on by itself
    final now = ref.watch(clockProvider).nowDhaka();
    final name = user?.name.of(lang).split(' ').first ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.screen, Space.s12, Space.s12, Space.s12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(greetingFor(l, now.hour, name), style: t.headlineSmall!.copyWith(fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: Space.s8),
          // FR-M-151: the chip takes at most half the row; the greeting keeps the rest.
          Flexible(child: SyncChip(onTap: () => context.push('/sync'))),
        ]),
        const SizedBox(height: Space.s2),
        Padding(
          padding: const EdgeInsets.only(right: Space.s4),
          // One line: the date keeps its room (up to 55 %), the ERP age takes the rest and ends in "…" when it must.
          child: LayoutBuilder(
            builder: (context, box) => Row(key: const Key('home-date-line'), children: [
              Icon(Icons.calendar_today_rounded, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: Space.s4),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55),
                child: Text(f.date(ref.watch(todayProvider), withYear: true), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: Space.s12),
              // FR-M-088: when the office last read the ERP.
              Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: ErpUpdatedLine(now: ref.watch(clockProvider).nowUtc()))),
            ]),
          ),
        ),
        // Owner report 2026-12-03: the first download continues here after its first page.
        const Padding(padding: EdgeInsets.only(right: Space.s4), child: SnapshotDownloadChip()),
      ]),
    );
  }
}

/// "Today's work list" over the sections.
class _WorkListTitle extends StatelessWidget {
  const _WorkListTitle();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.screen, Space.s32, Space.screen, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(header: true, child: Text(l.homeWorkListTitle, style: t.titleLarge)),
        const SizedBox(height: Space.s2),
        Text(l.homeWorkListBody, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
        // FR-M-143: off duty no location is read, so the rows show no distance; say why.
        const DistanceOffDutyHint(padding: EdgeInsets.only(top: Space.s4)),
      ]),
    );
  }
}

/// Section header: a toned icon square, the title and a toned count pill.
class _ToneHeader extends ConsumerWidget {
  const _ToneHeader({super.key, required this.title, required this.icon, required this.count, required this.style});
  final String title;
  final IconData icon;
  final int count;
  final StatusStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final n = ref.watch(fmtProvider).num(count);
    return Semantics(
      header: true,
      label: '$title, $n',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s20, Space.screen, Space.s12),
        child: Row(children: [
          Container(
            width: Space.s32,
            height: Space.s32,
            decoration: BoxDecoration(color: style.bg, borderRadius: Radii.brMd),
            child: Icon(icon, size: 18, color: style.fg),
          ),
          const SizedBox(width: Space.s12),
          Flexible(child: Text(title, style: t.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: Space.s8),
          DecoratedBox(
            decoration: BoxDecoration(color: style.bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s8 + 2, vertical: Space.s2),
              child: Text(n, style: AppTheme.tabular(t.labelMedium!).copyWith(color: style.fg, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The one card style of Home: surface, 16 dp corners, hairline border, a soft shadow in light mode.
class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: Radii.brXl,
        border: Border.all(color: cs.outlineVariant),
        boxShadow: Shadows.of(Theme.of(context).brightness, Shadows.sm),
      ),
      child: ClipRRect(borderRadius: Radii.brXl, child: Material(type: MaterialType.transparency, child: child)),
    );
  }
}

/// An empty or error state inside the card style, so the page keeps its rhythm.
class _CalmCard extends StatelessWidget {
  const _CalmCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s16, Space.screen, 0),
        child: _SurfaceCard(child: SizedBox(width: double.infinity, child: child)),
      );
}

/// Loading: three skeleton rows in the shape of the work rows (no spinner, no layout jump).
class _WorkSkeleton extends StatelessWidget {
  const _WorkSkeleton();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: Radii.brSm));
    Widget row() => Padding(
          padding: const EdgeInsets.all(Space.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: bar(160, 18))), bar(72, 18)]),
            const SizedBox(height: Space.s8),
            bar(120, 12),
            const SizedBox(height: Space.s12),
            Row(children: [
              for (var i = 0; i < 4; i++) ...[bar(Space.s32, Space.s32), const SizedBox(width: Space.s8)],
              const Spacer(),
              bar(96, Sizes.minTarget - Space.s8),
            ]),
          ]),
        );
    return Semantics(
      label: AppLocalizations.of(context).homeLoading,
      liveRegion: true,
      excludeSemantics: true,
      child: Padding(
        key: const Key('today-skeleton'),
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s20, Space.screen, 0),
        child: _SurfaceCard(
          child: Column(children: [
            for (var i = 0; i < 3; i++) ...[if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16), row()],
          ]),
        ),
      ),
    );
  }
}

/// Top gap before an extension card that collapses when the card renders
/// nothing (e.g. no visit suggestion), so hidden cards leave no hole.
class _Gap extends SingleChildRenderObjectWidget {
  const _Gap({required Widget super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGap(Space.cardGap);
}

class _RenderGap extends RenderShiftedBox {
  _RenderGap(this.gap) : super(null);
  final double gap;

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(constraints.deflate(EdgeInsets.only(top: gap)), parentUsesSize: true);
    final shown = c.size.height > 0;
    (c.parentData! as BoxParentData).offset = Offset(0, shown ? gap : 0);
    size = constraints.constrain(Size(c.size.width, shown ? c.size.height + gap : 0));
  }
}

/// "পরের গ্রাহক" (FR-M-147): the open customer nearest to the phone, with Collect and Navigate. Only on duty (a
/// distance needs a location, read only on duty: CLAUDE.md §2.6); a tap on the card opens the customer.
class _NextCustomer extends ConsumerWidget {
  const _NextCustomer({required this.customer, required this.canCollect});
  final Customer customer;
  final bool canCollect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final c = customer;
    return _SurfaceCard(
      key: const Key('home-next-customer'),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: Radii.brLg,
          onTap: () => context.push('/customers/${c.id}'),
          child: Padding(
            padding: const EdgeInsets.all(Space.s16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(header: true, child: Text(l.homeNextCustomer, style: t.labelLarge!.copyWith(color: cs.primary))),
              const SizedBox(height: Space.s4),
              Row(children: [
                Expanded(child: Text(c.nameOf(lang), style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: Space.s8),
                MoneyText(c.outstanding, style: AppTheme.tabular(t.titleMedium!)),
              ]),
              Text(
                [f.distance(c.distanceM!), ?c.address].join(' · '),
                style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Space.s12),
              Row(children: [
                if (canCollect) Expanded(child: _QuickCollect(customerId: c.id)),
                if (canCollect && c.hasPin) const SizedBox(width: Space.s8),
                if (c.hasPin)
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('home-next-navigate'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, Sizes.minTarget)),
                      onPressed: () async {
                        final opened = await launchNavigate(c.row.lat!, c.row.lng!, c.row.nameBn);
                        if (!opened && context.mounted) showAppSnack(context, l.navigateFailed, icon: Icons.error_outline_rounded);
                      },
                      icon: const Icon(Icons.directions_rounded),
                      label: Text(l.actionNavigate),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _QuickCollect extends StatelessWidget {
  const _QuickCollect({required this.customerId});
  final String customerId;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // A button that looks like one (owner request 2026-11-23): tonal, icon and word, 48 dp high.
    return FilledButton.tonalIcon(
      key: ValueKey('collect-$customerId'),
      style: FilledButton.styleFrom(minimumSize: const Size(0, Sizes.minTarget), padding: const EdgeInsets.symmetric(horizontal: Space.s16)),
      onPressed: () => context.push('/collect/$customerId'),
      icon: const Icon(Icons.payments_rounded),
      label: Text(l.actionCollect),
    );
  }
}

/// Quick actions (FR-M-083, design guide §5.1): the shortcuts features give through their manifests
/// (`quickActions`), as one card with full rows of three equal cells: nine, six or three. A feature that is
/// off, or that the user may not use, gives none, and the rest move up.
class _QuickGrid extends ConsumerWidget {
  const _QuickGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(accessProvider);
    final all = [
      for (final m in ref.watch(featureManifestsProvider))
        if (access.flag(m.flag))
          for (final a in m.quickActions)
            if ((a.permission == null || access.can(a.permission!)) && (a.visible?.call(ref) ?? true)) a,
    ]..sort((a, b) => a.order.compareTo(b.order));
    final shown = all.take(quickGridCount(all.length)).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final perRow = shown.length < 3 ? shown.length : 3;
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).quickActionsA11y,
      child: _SurfaceCard(
        child: Padding(
          padding: const EdgeInsets.all(Space.s4),
          // Every row as tall as the tallest: the cells are one size whatever their labels need.
          child: IntrinsicHeight(
            key: const Key('quick-grid'),
            child: Column(children: [
              for (var i = 0; i < shown.length; i += perRow)
                Expanded(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final a in shown.sublist(i, i + perRow)) Expanded(child: _QuickCell(action: a)),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// One shortcut: the icon in its tone's circle (`action.*`), the label on up to two lines, a count badge for
/// what waits behind it, and for attendance the done / still-to-do mark with its words.
class _QuickCell extends ConsumerWidget {
  const _QuickCell({required this.action});
  final QuickActionDef action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final tone = context.actionColors.of(action.tone);
    final label = action.label(l);
    final count = action.badge?.call(ref) ?? 0;
    final state = action.state?.call(ref, l);
    final mark = state == null ? null : (state.done ? context.semanticColors.success : context.semanticColors.warning);
    void open() => context.push(action.route);
    return Semantics(
      button: true,
      label: [count > 0 ? l.quickBadgeA11y(label, f.num(count)) : label, if (state != null) state.label].join(', '),
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        key: ValueKey('quick-${action.id}'),
        borderRadius: Radii.brLg,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.row3),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.s4, Space.s12, Space.s4, Space.s12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Badge(
                isLabelVisible: count > 0,
                label: Text(f.num(count)),
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: Space.s40,
                    height: Space.s40,
                    decoration: BoxDecoration(color: tone.bg, shape: BoxShape.circle),
                    child: Icon(action.icon, size: 22, color: tone.fg),
                  ),
                  if (state != null && mark != null)
                    PositionedDirectional(
                      top: -Space.s4,
                      end: -Space.s8,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(color: mark.bg, shape: BoxShape.circle, border: Border.all(color: mark.fg)),
                        child: Icon(state.done ? Icons.check_rounded : Icons.priority_high_rounded, size: 12, color: mark.fg),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: Space.s8),
              Text(label, style: t.labelMedium!.copyWith(color: cs.onSurface), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (state != null && mark != null) ...[
                const SizedBox(height: Space.s2),
                Text(state.label, style: t.labelSmall!.copyWith(color: mark.fg, fontWeight: FontWeight.w700), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Which overview tab is open on Home (one at a time, or none).
enum _Overview { collected, attendance }

/// Collected today and Attendance (owner request 2026-12-09, FR-M-004 / FR-M-005): two compact tabs side by side,
/// each a title, one key figure and a "View details" pill. A tap opens that tab's details full width under both;
/// the open tab is filled and joined to its panel, the other stays plain. A second tap closes it. Without
/// attendance for this user, Collected today is the only tab.
class _OverviewPair extends ConsumerStatefulWidget {
  const _OverviewPair();
  @override
  ConsumerState<_OverviewPair> createState() => _OverviewPairState();
}

class _OverviewPairState extends ConsumerState<_OverviewPair> {
  _Overview? _open;

  void _toggle(_Overview o) => setState(() => _open = _open == o ? null : o);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final totals = ref.watch(todayTotalsProvider).value ?? const DayTotals();
    final target = _myTarget(ref)?.amountPoisha ?? 0;
    final ratio = target <= 0 ? 0.0 : (totals.total / target).clamp(0.0, 1.0);
    final withDuty = ref.watch(attendanceShownProvider);
    final open = withDuty || _open != _Overview.attendance ? _open : null;

    final collected = _OverviewTab(
      tabKey: 'overview-collected',
      icon: Icons.account_balance_wallet_rounded,
      title: l.todayCollected,
      a11y: l.todayCollectedDetails,
      open: open == _Overview.collected,
      onTap: () => _toggle(_Overview.collected),
      figure: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: MoneyText(totals.total, key: const Key('collected-total'), style: AppTheme.tabular(t.titleLarge!).copyWith(fontWeight: FontWeight.w700)),
        ),
        Text(
          target > 0 ? l.homeTargetPct(f.num((ratio * 100).floor())) : l.boardCount(f.num(totals.count)),
          key: const Key('collected-count'),
          style: t.labelMedium!.copyWith(color: ratio >= 1 ? context.semanticColors.success.fg : (open == _Overview.collected ? cs.onPrimaryContainer : cs.onSurfaceVariant)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ]),
    );
    final attendance = _OverviewTab(
      tabKey: 'overview-attendance',
      icon: Icons.event_available_rounded,
      title: l.meAttendance,
      a11y: l.dutyDetails,
      open: open == _Overview.attendance,
      onTap: () => _toggle(_Overview.attendance),
      figure: const DutyGlance(),
    );

    return Column(key: const Key('today-overview'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: collected),
          if (withDuty) ...[const SizedBox(width: Space.s8), Expanded(child: attendance)],
        ]),
      ),
      AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Motion.base,
        curve: Motion.standard,
        alignment: Alignment.topCenter,
        child: open == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: Space.s8),
                child: _OverviewPanel(
                  panelKey: open == _Overview.collected ? 'overview-collected-panel' : 'overview-attendance-panel',
                  child: open == _Overview.collected ? const _CollectedDetails() : const _AttendanceDetails(),
                ),
              ),
      ),
    ]);
  }
}

/// My target for today (1.10.0, from the last pull; ignored once stale or with targets off).
MyTarget? _myTarget(WidgetRef ref) {
  final my = ref.watch(myTargetProvider);
  return ref.watch(accessProvider).flag('module.targets') && my != null && my.businessDate == ref.watch(todayProvider) ? my : null;
}

/// One overview tab: icon and title, the key figure, and the "View details ▾ / Hide ▴" pill. The whole tab is the
/// button (at least 48 dp). Open: filled in the primary container colour with a primary outline, like its panel.
class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.tabKey, required this.icon, required this.title, required this.a11y, required this.open, required this.onTap, required this.figure});
  final String tabKey;
  final IconData icon;
  final String title;
  final String a11y;
  final bool open;
  final VoidCallback onTap;
  final Widget figure;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final fg = open ? cs.onPrimaryContainer : cs.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: open,
      expanded: open,
      label: a11y,
      child: Material(
        key: Key(tabKey),
        color: open ? cs.primaryContainer : cs.surface,
        shape: RoundedRectangleBorder(borderRadius: Radii.brXl, side: BorderSide(color: open ? cs.primary : cs.outlineVariant, width: open ? 1.5 : 1)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.minTarget),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.s12, Space.s8, Space.s8, Space.s8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(icon, size: 16, color: open ? cs.onPrimaryContainer : cs.primary),
                  const SizedBox(width: Space.s4),
                  Expanded(child: Text(title, style: t.labelLarge!.copyWith(color: fg), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: Space.s2),
                figure,
                const Spacer(),
                const SizedBox(height: Space.s4),
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: open ? cs.primary : cs.primary.withValues(alpha: 0.12),
                      borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(Space.s8, Space.s2, Space.s4, Space.s2),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(
                          child: Text(
                            open ? l.expandHide : l.homeViewDetails,
                            style: t.labelMedium!.copyWith(color: open ? cs.onPrimary : cs.primary, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: Motion.base,
                          child: Icon(Icons.expand_more_rounded, size: 18, color: open ? cs.onPrimary : cs.primary),
                        ),
                      ]),
                    ),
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

/// The open tab's details: the card style of Home with the open tab's primary outline.
class _OverviewPanel extends StatelessWidget {
  const _OverviewPanel({required this.panelKey, required this.child});
  final String panelKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      key: Key(panelKey),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: Radii.brXl,
        border: Border.all(color: cs.primary, width: 1.5),
        boxShadow: Shadows.of(Theme.of(context).brightness, Shadows.sm),
      ),
      child: Padding(padding: const EdgeInsets.all(Space.s12), child: child),
    );
  }
}

/// Collected today, opened: the target and its bar, today's money in four plain numbers (two by two), the visits
/// (with the visit target when there is one) and the way to the Deposit screen.
class _CollectedDetails extends ConsumerWidget {
  const _CollectedDetails();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final access = ref.watch(accessProvider);
    final totals = ref.watch(todayTotalsProvider).value ?? const DayTotals();
    final split = ref.watch(todayVisitSplitProvider).value ?? (solo: 0, coWork: 0);
    final mine = _myTarget(ref);
    final target = mine?.amountPoisha ?? 0;
    final ratio = target <= 0 ? 0.0 : (totals.total / target).clamp(0.0, 1.0);
    final visitTarget = mine?.visits ?? 0.0;
    final credit = ref.watch(todayVisitCreditProvider);
    final visitRatio = visitTarget <= 0 ? 0.0 : (credit / visitTarget).clamp(0.0, 1.0);
    final offDay = mine != null && !mine.workingDay;
    final showCash = access.flag('module.cash') && access.can(Perm.cashView);
    final done = context.semanticColors.success.fg;

    Widget bar(double v, Color c) => ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
          child: LinearProgressIndicator(value: v, minHeight: 6, color: c),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Target: words on the left, the share met on the right, the bar under both.
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Wrap(spacing: Space.s8, runSpacing: Space.s2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(target > 0 ? l.todayOfTarget(f.money(target)) : (offDay ? l.todayOffDay : l.todayNoTarget), style: AppTheme.tabular(t.bodyMedium!).copyWith(color: cs.onSurfaceVariant)),
            if (ratio >= 1)
              _TargetMet(label: l.todayTargetMet)
            else if (mine?.source == 'personal' && target > 0)
              Text(l.todayTargetPersonal, style: t.labelMedium!.copyWith(color: cs.primary)),
          ]),
        ),
        if (target > 0) Text(l.homeTargetPct(f.num((ratio * 100).floor())), style: AppTheme.tabular(t.labelLarge!).copyWith(color: ratio >= 1 ? done : cs.onSurfaceVariant)),
      ]),
      if (target > 0) ...[const SizedBox(height: Space.s4), bar(ratio, ratio >= 1 ? done : cs.primary)],
      const SizedBox(height: Space.s12),
      CollectedTiles(
        cash: totals.cash,
        nonCash: totals.mobile,
        deposited: showCash ? ref.watch(todayDepositedProvider).value ?? 0 : null,
        inHand: showCash ? ref.watch(cashOnHandProvider).value?.onHand ?? 0 : null,
      ),
      const SizedBox(height: Space.s8),
      // FR-M-146 (UX audit item 2, ADR-M68): what the ERP has posted and what still waits, as two numbers that are
      // never added together (CLAUDE.md §2.4).
      _ErpSplit(rows: ref.watch(todayCollectionsProvider).value ?? const []),
      const SizedBox(height: Space.s12),
      Row(children: [
        Icon(Icons.where_to_vote_outlined, size: 18, color: cs.onSurfaceVariant),
        const SizedBox(width: Space.s8),
        Expanded(
          child: Text(
            [l.todayVisits, if (split.coWork > 0) l.todayVisitsJoint(f.num(split.coWork))].join(' · '),
            style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: Space.s8),
        Text(
          visitTarget > 0 ? l.todayVisitTargetOf(f.dec(credit), f.dec(visitTarget)) : f.num(split.solo + split.coWork),
          key: const Key('collected-visits'),
          style: AppTheme.tabular(t.titleSmall!).copyWith(color: visitTarget > 0 && visitRatio >= 1 ? done : null),
        ),
      ]),
      if (visitTarget > 0) ...[const SizedBox(height: Space.s4), bar(visitRatio, visitRatio >= 1 ? done : cs.primary)],
      if (showCash) ...[
        const SizedBox(height: Space.s8),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const Key('collected-open-deposit'),
            style: TextButton.styleFrom(minimumSize: const Size(Sizes.minTarget, Sizes.minTarget)),
            onPressed: () => context.push('/cash/deposit'),
            icon: const Icon(Icons.savings_rounded),
            label: Text(l.homeOpenDeposit),
          ),
        ),
      ],
    ]);
  }
}

/// Attendance, opened: the day's facts and the way to the Attendance screen (where work starts and ends).
class _AttendanceDetails extends StatelessWidget {
  const _AttendanceDetails();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const DutyDetails(),
      const SizedBox(height: Space.s4),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton.icon(
          key: const Key('attendance-open'),
          style: TextButton.styleFrom(minimumSize: const Size(Sizes.minTarget, Sizes.minTarget)),
          onPressed: () => context.push('/attendance'),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(l.homeOpenAttendance),
        ),
      ),
    ]);
  }
}

/// The four work counts (owner request 2026-12-09: their own row): promised today, due today, overdue and broken
/// promise, in their status colours. A tap picks that filter of the work list and brings its section up; a zero
/// is quiet and does nothing. Without promises for this user, three.
class _WorkCounts extends StatelessWidget {
  const _WorkCounts({required this.priorities, required this.onKpi, this.broken, this.doneCount = 0});
  final TodayPriorities priorities;

  /// FR-M-146 (UX audit item 2, ADR-M68): customers of today's three groups already handled; with the counts left,
  /// one line "আজ X/Y জন হয়ে গেছে" and a thin bar over the tiles. Shown once something is handled.
  final int doneCount;
  final ValueChanged<HomeFilter> onKpi;

  /// How many customers are in the broken list (FR-M-086); null when promises are off for this user.
  final int? broken;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final st = context.statusColors;
    final p = priorities;
    final n = broken == null ? 3 : 4;
    // Screen margins, the card's padding and the gaps between tiles, then each tile's own padding.
    final labelWidth = (MediaQuery.sizeOf(context).width - 2 * Space.screen - 2 * Space.s8 - (n - 1) * Space.s8) / n - 2 * Space.s4 - 2;
    final tiles = <Widget>[
      _Kpi(label: l.homeKpiPromised, count: p.promised.length, style: st.of(AppStatus.promised), labelWidth: labelWidth, onTap: () => onKpi(HomeFilter.promised)),
      _Kpi(label: l.homeKpiDue, count: p.due.length, style: st.of(AppStatus.dueToday), labelWidth: labelWidth, onTap: () => onKpi(HomeFilter.due)),
      _Kpi(label: l.homeKpiOverdue, count: p.overdue.length, style: st.of(AppStatus.overdue), labelWidth: labelWidth, onTap: () => onKpi(HomeFilter.overdue)),
      if (broken != null)
        _Kpi(kpiKey: const Key('home-kpi-broken'), label: l.homeKpiBroken, count: broken!, style: context.semanticColors.danger, labelWidth: labelWidth, onTap: () => onKpi(HomeFilter.brokenPromise)),
    ];
    final row = IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const SizedBox(width: Space.s8), Expanded(child: tiles[i])],
      ]),
    );
    return _SurfaceCard(
      key: const Key('home-work-counts'),
      child: Padding(
        padding: const EdgeInsets.all(Space.s8),
        child: doneCount == 0 ? row : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_DayProgress(done: doneCount, left: p.promised.length + p.due.length + p.overdue.length), const SizedBox(height: Space.s8), row]),
      ),
    );
  }
}

/// "আজ X/Y জন হয়ে গেছে" over a thin bar (FR-M-146): customers handled today out of today's groups. A local count
/// of this phone's own work; it says nothing about money in the ERP.
class _DayProgress extends ConsumerWidget {
  const _DayProgress({required this.done, required this.left});
  final int done;
  final int left;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final total = done + left;
    final ratio = total == 0 ? 0.0 : done / total;
    final text = l.homeDayProgress(f.num(done), f.num(total));
    return Semantics(
      key: const Key('home-day-progress'),
      label: text,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s4, Space.s4, Space.s4, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Icons.check_circle_outline_rounded, size: 18, color: context.semanticColors.success.fg),
            const SizedBox(width: Space.s8),
            Expanded(child: Text(text, style: AppTheme.tabular(t.bodyMedium!), maxLines: 2)),
          ]),
          const SizedBox(height: Space.s4),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
            child: LinearProgressIndicator(value: ratio, minHeight: 6, color: context.semanticColors.success.fg, backgroundColor: cs.surfaceContainerHighest),
          ),
        ]),
      ),
    );
  }
}

/// One work count in its status colour (a zero is shown quietly, in the neutral tone).
class _Kpi extends ConsumerWidget {
  const _Kpi({this.kpiKey, required this.label, required this.count, required this.style, required this.onTap, required this.labelWidth});
  final Key? kpiKey;

  /// The room for the label (no LayoutBuilder: the row is measured with IntrinsicHeight).
  final double labelWidth;
  final String label;
  final int count;
  final StatusStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    final n = ref.watch(fmtProvider).num(count);
    final zero = count == 0;
    final fg = zero ? cs.onSurfaceVariant : style.fg;
    return Semantics(
      button: true,
      label: l.homeKpiLabel(label, n),
      excludeSemantics: true,
      child: Material(
        key: kpiKey,
        color: zero ? cs.surfaceContainer : style.bg,
        borderRadius: Radii.brLg,
        child: InkWell(
          borderRadius: Radii.brLg,
          onTap: zero ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s4, vertical: Space.s8),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(n, style: AppTheme.tabular(t.titleLarge!).copyWith(color: fg, fontWeight: FontWeight.w700), maxLines: 1),
                Text(label, style: _wordsFit(context, label, t.labelSmall!.copyWith(color: fg), labelWidth), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// [style], made just small enough that the longest word of [text] fits [width]: a quarter-width tile at font
/// scale 1.3 wraps between words ("Broken / promise") and never inside one ("Overdu / e").
TextStyle _wordsFit(BuildContext context, String text, TextStyle style, double width) {
  if (!width.isFinite || width <= 0) return style;
  final scaler = MediaQuery.textScalerOf(context);
  var longest = 0.0;
  for (final w in text.split(' ')) {
    final p = TextPainter(text: TextSpan(text: w, style: style), textDirection: Directionality.of(context), textScaler: scaler, maxLines: 1)..layout();
    if (p.width > longest) longest = p.width;
    p.dispose();
  }
  if (longest <= width) return style;
  return style.copyWith(fontSize: (style.fontSize ?? 12) * width / longest * 0.98);
}

/// "Target met" pill (success tone).
class _TargetMet extends StatelessWidget {
  const _TargetMet({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final st = context.semanticColors.success;
    return DecoratedBox(
      decoration: BoxDecoration(color: st.bg, borderRadius: Radii.brSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.emoji_events_rounded, size: 16, color: st.fg),
          const SizedBox(width: Space.s4),
          Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: st.fg), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ),
    );
  }
}

/// Today's money in four plain numbers (owner request 2026-12-05; restyled 2026-12-09): collected as cash, collected
/// as mobile / bank, deposited, and cash still in hand, two by two on soft tiles with tabular figures that shrink
/// rather than wrap. [deposited] and [inHand] are null when the cash module is off for the user.
class CollectedTiles extends ConsumerWidget {
  const CollectedTiles({super.key, required this.cash, required this.nonCash, this.deposited, this.inHand});
  final int cash;
  final int nonCash;
  final int? deposited;
  final int? inHand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final tiles = <Widget>[
      _MoneyTile(tileKey: 'collected-cash', icon: Icons.payments_outlined, label: l.cashTodayCash, value: f.money(cash)),
      _MoneyTile(tileKey: 'collected-noncash', icon: Icons.phone_android_rounded, label: l.cashTodayMobile, value: f.money(nonCash)),
      if (deposited != null) _MoneyTile(tileKey: 'collected-deposited', icon: Icons.account_balance_rounded, label: l.todayDeposited, value: f.money(deposited!)),
      if (inHand != null) _MoneyTile(tileKey: 'collected-inhand', icon: Icons.account_balance_wallet_outlined, label: l.todayCashInHand, value: f.money(inHand!)),
    ];
    return Column(children: [
      for (var i = 0; i < tiles.length; i += 2) ...[
        if (i > 0) const SizedBox(height: Space.s8),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: tiles[i]),
            const SizedBox(width: Space.s8),
            Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox.shrink()),
          ]),
        ),
      ],
    ]);
  }
}

/// Today's collections by ERP state: "ইআরপিতে উঠেছে ৳X" and "ইআরপির অপেক্ষায় ৳Y", side by side, never summed.
class _ErpSplit extends ConsumerWidget {
  const _ErpSplit({required this.rows});
  final List<CollectionRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    var posted = 0, pending = 0;
    for (final r in rows) {
      if (r.status == 'posted' || r.status == 'resolved_posted') {
        posted += r.amountPoisha;
      } else {
        pending += r.amountPoisha;
      }
    }
    final style = AppTheme.tabular(t.bodyMedium!).copyWith(color: cs.onSurfaceVariant);
    return Wrap(key: const Key('collected-erp-split'), spacing: Space.s16, runSpacing: Space.s4, children: [
      Text('${l.perfPosted}: ${f.money(posted)}', key: const Key('collected-erp-posted'), style: style),
      Text('${l.perfPendingErp}: ${f.money(pending)}', key: const Key('collected-erp-pending'), style: style.copyWith(color: pending > 0 ? context.statusColors.of(AppStatus.pending).fg : null)),
    ]);
  }
}

class _MoneyTile extends StatelessWidget {
  const _MoneyTile({required this.tileKey, required this.icon, required this.label, required this.value});
  final String tileKey;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: '$label $value',
      child: ExcludeSemantics(
        child: Container(
          key: Key(tileKey),
          constraints: const BoxConstraints(minHeight: Sizes.minTarget),
          padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
          decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: Radii.brMd),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Row(children: [
              Icon(icon, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: Space.s4),
              Flexible(child: Text(label, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: Space.s2),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, maxLines: 1, style: AppTheme.tabular(t.titleMedium!))),
          ]),
        ),
      ),
    );
  }
}

class _CashWarning extends ConsumerWidget {
  const _CashWarning();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cash = ref.watch(cashOnHandProvider).value;
    final access = ref.watch(accessProvider);
    if (cash == null || cash.limit <= 0 || !access.flag('module.cash')) return const SizedBox.shrink();
    final s = cashState(cash.onHand, cash.limit);
    if (s == CashState.ok) return const SizedBox.shrink();
    final pct = (cash.onHand * 100 ~/ cash.limit);
    return _Gap(
      child: InfoBanner(
        icon: Icons.account_balance_wallet_rounded,
        tone: s == CashState.exceeded ? BannerTone.danger : BannerTone.warning,
        text: AppLocalizations.of(context).todayCashWarning(ref.watch(fmtProvider).num(pct)),
        onTap: () => context.push('/cash/deposit'),
      ),
    );
  }
}

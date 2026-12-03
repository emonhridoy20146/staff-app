import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_more_domain.dart' show shiftMonth;
import 'admin_ops_data.dart';
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_stats_domain.dart';
import 'admin_widgets.dart';

/// One staff member's work (owner request 2026-12-03, contract 1.62.0 FR-REP-012): a day or a month by arrows;
/// visits, collections (field money with what the ERP has and what it does not yet; the ERP's own figure apart),
/// promises with the customers promised again and again, pins, places, customer edits, attendance; where the
/// person stands among everyone in scope; and a tap on a counter opens the rows behind it.
class AdminStaffStatsScreen extends ConsumerStatefulWidget {
  const AdminStaffStatsScreen({super.key, required this.userId, this.name});
  final String userId;
  final String? name;

  @override
  ConsumerState<AdminStaffStatsScreen> createState() => _AdminStaffStatsScreenState();
}

class _AdminStaffStatsScreenState extends ConsumerState<AdminStaffStatsScreen> {
  StatsPeriod _period = StatsPeriod.month;
  late String _day = ref.read(clockProvider).businessDate();
  RankBy _rankBy = RankBy.collected;

  void _move(int by) => setState(() {
        _day = _period == StatsPeriod.day ? shiftDate(_day, by) : '${shiftMonth(_day.substring(0, 7), by)}-01';
      });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final today = ref.read(clockProvider).businessDate();
    final date = statsDateOf(_period, _day);
    final atEnd = _period == StatsPeriod.day ? _day.compareTo(today) >= 0 : date.compareTo(today.substring(0, 7)) >= 0;
    final ask = (period: _period, date: date);
    final who = ref.watch(adminStaffLabelProvider)(widget.userId, widget.name);
    return AdminGate(
      title: l.adminStatsTitle,
      anyOf: const [Perm.reportView],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
          child: SegmentedButton<StatsPeriod>(
            key: const Key('admin-stats-period'),
            segments: [
              ButtonSegment(value: StatsPeriod.day, label: Text(l.adminStatsDay), icon: const Icon(Icons.today_rounded)),
              ButtonSegment(value: StatsPeriod.month, label: Text(l.adminStatsMonth), icon: const Icon(Icons.calendar_month_rounded)),
            ],
            selected: {_period},
            onSelectionChanged: (v) => setState(() {
              _period = v.first;
              if (_day.compareTo(today) > 0) _day = today;
            }),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(key: const Key('admin-stats-prev'), tooltip: _period == StatsPeriod.day ? l.adminPrevDay : l.adminPrevMonth, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => _move(-1)),
          Text(
            _period == StatsPeriod.day ? (_day == today ? l.adminTodayDate(f.date(_day)) : f.date(_day, withYear: true)) : f.month(date),
            key: const Key('admin-stats-date'),
            style: t.titleSmall,
          ),
          IconButton(
            key: const Key('admin-stats-next'),
            tooltip: _period == StatsPeriod.day ? l.adminNextDay : l.adminNextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: atEnd ? null : () => _move(1),
          ),
        ]),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => adminRefresh(ref, adminStaffActivityProvider(ask)),
            child: AdminBody<StaffActivityReport>(
              value: ref.watch(adminStaffActivityProvider(ask)),
              onRetry: () => ref.invalidate(adminStaffActivityProvider(ask)),
              builder: (r) {
                final s = r.of(widget.userId);
                if (s == null) return [Text(who, style: t.titleMedium), const SizedBox(height: Space.s8), emptyLine(l.adminStatsNone, key: const Key('admin-stats-none'))];
                return [
                  Text(who, key: const Key('admin-stats-who'), style: t.titleMedium),
                  const SizedBox(height: Space.s8),
                  _Places(report: r, userId: widget.userId),
                  _Section(title: l.adminStatsVisits, icon: Icons.directions_walk_rounded, children: [
                    KpiGrid(cells: [
                      KpiCell(label: l.adminStatsVisitsCount, value: f.num(s.visits)),
                      KpiCell(label: l.adminStatsUnique, value: f.num(s.uniqueCustomers)),
                      KpiCell(label: l.adminStatsCowork, value: f.num(s.coworkVisits)),
                      KpiCell(label: l.adminStatsDistance, value: l.adminStatsKm(f.dec(s.distanceKm))),
                    ]),
                  ]),
                  _Section(title: l.adminStatsCollections, icon: Icons.payments_rounded, children: [
                    KpiGrid(cells: [
                      KpiCell(label: l.adminStatsCollected(f.num(s.collectionCount)), value: f.money(s.collectedPoisha)),
                      KpiCell(label: l.adminStatsInErp, value: f.money(s.postedPoisha)),
                    ]),
                    if (s.pendingInErpPoisha > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.s8),
                        child: Row(children: [
                          const PendingInErpChip(),
                          const SizedBox(width: Space.s8),
                          Text(f.money(s.pendingInErpPoisha), key: const Key('admin-stats-pending'), style: t.titleSmall),
                        ]),
                      ),
                    const SizedBox(height: Space.s8),
                    _ErpFigures(s: s, report: r),
                  ]),
                  _Section(title: l.adminStatsPromises, icon: Icons.handshake_rounded, children: [
                    KpiGrid(cells: [
                      KpiCell(label: l.adminStatsMade, value: f.num(s.promisesMade)),
                      KpiCell(label: l.adminStatsKept, value: f.num(s.promisesKept), color: context.semanticColors.success.fg),
                      KpiCell(label: l.adminStatsBroken, value: f.num(s.promisesBroken), color: context.semanticColors.danger.fg),
                      KpiCell(label: l.adminStatsPartial, value: f.num(s.promisesPartial), color: context.semanticColors.warning.fg),
                    ]),
                    if (s.repeatPromises.isNotEmpty) ...[
                      const SizedBox(height: Space.s8),
                      Text(l.adminStatsRepeat(f.num(s.repeatCustomers)), style: t.labelLarge),
                      for (final rp in s.repeatPromises)
                        ListTile(
                          key: Key('admin-stats-repeat-${rp.customerId}'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(rp.code.isEmpty ? rp.name : '${rp.name} (${rp.code})'),
                          subtitle: Text(l.adminStatsRepeatLine(f.num(rp.count), f.num(rp.broken))),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: rp.customerId.isEmpty ? null : () => context.push('/customers/${rp.customerId}'),
                        ),
                      _DrillButton(label: l.adminStatsSeeAll, kind: StatsKind.repeatPromises, userId: widget.userId, ask: ask, name: widget.name),
                    ],
                  ]),
                  _Section(title: l.adminStatsFieldWork, icon: Icons.edit_location_alt_rounded, children: [
                    RowsCard(children: [
                      _Counter(
                        label: l.adminStatsPins,
                        value: f.num(s.pinsTotal),
                        sub: l.adminStatsPinsLine(f.num(s.pins['approved'] ?? 0), f.num(s.pins['rejected'] ?? 0), f.num(s.pins['pending'] ?? 0), f.num(s.pins['setDirectly'] ?? 0)),
                        kind: StatsKind.pins,
                        userId: widget.userId,
                        ask: ask,
                        name: widget.name,
                      ),
                      _Counter(label: l.adminStatsPlaces, value: f.num(s.placesCreated), kind: StatsKind.places, userId: widget.userId, ask: ask, name: widget.name),
                      _Counter(
                        label: l.adminStatsPhones,
                        value: f.num(s.phonesAdded + s.phonesRemoved),
                        sub: l.adminStatsPhonesLine(f.num(s.phonesAdded), f.num(s.phonesRemoved)),
                        kind: StatsKind.phones,
                        userId: widget.userId,
                        ask: ask,
                        name: widget.name,
                      ),
                      _Counter(label: l.adminStatsTags, value: f.num(s.tagRequests), kind: StatsKind.tagRequests, userId: widget.userId, ask: ask, name: widget.name),
                      _Counter(label: l.adminStatsNotes, value: f.num(s.notes), kind: StatsKind.notes, userId: widget.userId, ask: ask, name: widget.name),
                    ]),
                  ]),
                  _Section(title: l.adminStatsAttendance, icon: Icons.how_to_reg_rounded, children: [
                    KpiGrid(cells: [
                      KpiCell(label: l.adminStatsPresent, value: f.num(s.presentDays)),
                      KpiCell(label: l.adminStatsLate, value: f.num(s.lateDays), color: s.lateDays > 0 ? context.semanticColors.warning.fg : null),
                    ]),
                  ]),
                  _Ranking(report: r, userId: widget.userId, by: _rankBy, onBy: (b) => setState(() => _rankBy = b)),
                ];
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Space.cardGap),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: Space.s8),
              Expanded(child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleSmall))),
            ]),
            const SizedBox(height: Space.s8),
            ...children,
          ]),
        ),
      );
}

/// Where the person stands on the main measures: "কালেকশনে 1/4".
class _Places extends ConsumerWidget {
  const _Places({required this.report, required this.userId});
  final StaffActivityReport report;
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final n = report.items.length;
    if (n < 2) return const SizedBox.shrink();
    final tone = context.semanticColors.info;
    return Wrap(key: const Key('admin-stats-places'), spacing: Space.s8, runSpacing: Space.s8, children: [
      for (final by in RankBy.values)
        if (placeOf(report.items, userId, by) case final p?)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s4),
            decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brSm),
            child: Text(l.adminStatsPlace(rankLabel(l, by), f.num(p), f.num(n)), style: Theme.of(context).textTheme.labelLarge!.copyWith(color: tone.fg)),
          ),
    ]);
  }
}

String rankLabel(AppLocalizations l, RankBy by) => switch (by) {
      RankBy.collected => l.adminStatsCollections,
      RankBy.visits => l.adminStatsVisits,
      RankBy.promisesKept => l.adminStatsKept,
      RankBy.uniqueCustomers => l.adminStatsUnique,
    };

/// The ERP's own figure for the person, apart from field money and labelled with its time.
class _ErpFigures extends ConsumerWidget {
  const _ErpFigures({required this.s, required this.report});
  final StaffStats s;
  final StaffActivityReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    if (!s.erpLinked) return Text(l.adminStatsNotLinked, key: const Key('admin-stats-erp-unlinked'), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant));
    if (s.erpAmountPoisha == null) return Text(l.adminStatsErpNone, key: const Key('admin-stats-erp-none'), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant));
    return Container(
      key: const Key('admin-stats-erp'),
      padding: const EdgeInsets.all(Space.s12),
      decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: Radii.brMd),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.adminStatsErpTitle, style: t.labelLarge),
        const SizedBox(height: Space.s4),
        KeyValueRow(label: l.adminStatsErpCollected, value: Text(f.money(s.erpAmountPoisha!))),
        if (s.erpFieldAppPoisha != null) KeyValueRow(label: l.adminStatsErpField, value: Text(f.money(s.erpFieldAppPoisha!))),
        if (s.erpOfficePoisha != null) KeyValueRow(label: l.adminStatsErpOffice, value: Text(f.money(s.erpOfficePoisha!))),
        if (s.erpSalesPoisha != null) KeyValueRow(label: l.adminStatsErpSales(f.num(s.erpSalesCount ?? 0)), value: Text(f.money(s.erpSalesPoisha!))),
        Text(
          [l.adminStatsErpNote, if (report.erpFetchedAt != null) l.adminErpAsOf(f.dateTime(report.erpFetchedAt!))].join(' · '),
          style: t.bodySmall!.copyWith(color: report.erpStale ? context.semanticColors.warning.fg : cs.onSurfaceVariant),
        ),
      ]),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.value, required this.kind, required this.userId, required this.ask, this.sub, this.name});
  final String label;
  final String value;
  final String? sub;
  final StatsKind kind;
  final String userId;
  final StatsAsk ask;
  final String? name;

  @override
  Widget build(BuildContext context) => ListTile(
        key: Key('admin-stats-${statsKindKey(kind)}'),
        title: Text(label),
        subtitle: sub == null ? null : Text(sub!),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          const Icon(Icons.chevron_right_rounded),
        ]),
        onTap: () => openStatsItems(context, userId: userId, ask: ask, kind: kind, name: name),
      );
}

class _DrillButton extends StatelessWidget {
  const _DrillButton({required this.label, required this.kind, required this.userId, required this.ask, this.name});
  final String label;
  final StatsKind kind;
  final String userId;
  final StatsAsk ask;
  final String? name;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(key: Key('admin-stats-all-${statsKindKey(kind)}'), onPressed: () => openStatsItems(context, userId: userId, ask: ask, kind: kind, name: name), child: Text(label)),
      );
}

void openStatsItems(BuildContext context, {required String userId, required StatsAsk ask, required StatsKind kind, String? name}) => context.push(
      Uri(path: '/admin/staff/$userId/stats/${statsKindKey(kind)}', queryParameters: {'period': ask.period.name, 'date': ask.date, 'name': ?name}).toString(),
    );

/// Everyone in scope by one measure, this person highlighted.
class _Ranking extends ConsumerWidget {
  const _Ranking({required this.report, required this.userId, required this.by, required this.onBy});
  final StaffActivityReport report;
  final String userId;
  final RankBy by;
  final ValueChanged<RankBy> onBy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final who = ref.watch(adminStaffLabelProvider);
    final rows = ranking(report.items, by);
    if (rows.length < 2) return const SizedBox.shrink();
    String value(StaffStats s) => by == RankBy.collected ? f.money(s.collectedPoisha) : f.num(rankValue(s, by));
    return _Section(title: l.adminStatsRanking, icon: Icons.leaderboard_rounded, children: [
      Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
        for (final b in RankBy.values)
          ChoiceChip(
            key: Key('admin-rank-${b.name}'),
            label: Text(rankLabel(l, b)),
            selected: by == b,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => onBy(b),
          ),
      ]),
      const SizedBox(height: Space.s8),
      for (final r in rows)
        Container(
          key: Key('admin-rank-row-${r.s.userId}'),
          decoration: r.s.userId == userId ? BoxDecoration(color: cs.primaryContainer, borderRadius: Radii.brSm) : null,
          child: ListTile(
            dense: false,
            leading: CircleAvatar(radius: 16, child: Text(f.num(r.place), style: t.labelLarge)),
            title: Text(who(r.s.userId, r.s.name, code: r.s.branchCode), style: r.s.userId == userId ? t.titleSmall!.copyWith(color: cs.onPrimaryContainer) : null),
            trailing: Text(value(r.s), style: t.titleSmall!.copyWith(color: r.s.userId == userId ? cs.onPrimaryContainer : null)),
            onTap: r.s.userId == userId ? null : () => context.pushReplacement(Uri(path: '/admin/staff/${r.s.userId}/stats', queryParameters: {'name': r.s.name}).toString()),
          ),
        ),
    ]);
  }
}

// ── Drill-down ──────────────────────────────────────────────────────────────

String statsKindTitle(AppLocalizations l, StatsKind k) => switch (k) {
      StatsKind.pins => l.adminStatsPins,
      StatsKind.places => l.adminStatsPlaces,
      StatsKind.phones => l.adminStatsPhones,
      StatsKind.tagRequests => l.adminStatsTags,
      StatsKind.notes => l.adminStatsNotes,
      StatsKind.repeatPromises => l.adminStatsRepeatTitle,
    };

String pinStatusLabel(AppLocalizations l, String? s) => switch (s) {
      'pending' => l.adminStatsPinPending,
      'approved' => l.adminStatsPinApproved,
      'rejected' => l.adminStatsPinRejected,
      'auto_applied' => l.adminStatsPinAuto,
      'set' => l.adminStatsPinSet,
      _ => s ?? '',
    };

/// The rows behind one counter of the stats screen, newest first; a row about a customer opens the customer.
class AdminStatsItemsScreen extends ConsumerWidget {
  const AdminStatsItemsScreen({super.key, required this.userId, required this.kind, required this.period, required this.date, this.name});
  final String userId;
  final StatsKind kind;
  final StatsPeriod period;
  final String date;
  final String? name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final ask = (userId: userId, period: period, date: date, kind: kind);
    final who = ref.watch(adminStaffLabelProvider)(userId, name);
    return AdminGate(
      title: statsKindTitle(l, kind),
      anyOf: const [Perm.reportView],
      builder: (context) => PullToRefresh(
        onRefresh: () => adminRefresh(ref, adminStatsItemsProvider(ask)),
        child: AdminBody<List<StatsItem>>(
          value: ref.watch(adminStatsItemsProvider(ask)),
          onRetry: () => ref.invalidate(adminStatsItemsProvider(ask)),
          builder: (rows) => [
            Text([who, if (period == StatsPeriod.day) f.date(date, withYear: true) else f.month(date)].join(' · '), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: Space.s8),
            if (rows.isEmpty)
              emptyLine(l.adminNothingHere, key: const Key('admin-stats-items-empty'))
            else
              RowsCard(children: [
                for (final r in rows)
                  ListTile(
                    key: Key('admin-stats-item-${r.id}'),
                    title: Text(switch (kind) {
                      StatsKind.repeatPromises => r.customer ?? '—',
                      StatsKind.notes => r.text ?? '—',
                      StatsKind.pins => r.customer ?? '—',
                      _ => r.label ?? r.summary ?? '—',
                    }),
                    subtitle: Text([
                      if (kind == StatsKind.pins) pinStatusLabel(l, r.status),
                      if (kind == StatsKind.repeatPromises && r.count != null) l.adminStatsRepeatLine(f.num(r.count!), f.num(r.broken ?? 0)),
                      if (kind == StatsKind.notes && r.customer != null) r.customer!,
                      if (kind != StatsKind.pins && kind != StatsKind.notes && kind != StatsKind.repeatPromises && r.summary != null && r.summary != r.label) r.summary!,
                      if (r.at != null) f.dateTime(r.at!),
                    ].where((s) => s.isNotEmpty).join(' · ')),
                    trailing: r.customerId == null ? null : const Icon(Icons.chevron_right_rounded),
                    onTap: r.customerId == null ? null : () => context.push('/customers/${r.customerId}'),
                  ),
              ]),
          ],
        ),
      ),
    );
  }
}

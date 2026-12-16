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
import 'admin_actions.dart';
import 'admin_data.dart';
import 'admin_ops_data.dart';
import 'admin_ops_domain.dart';
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_widgets.dart';

/// Needs attention and promises with their context (owner request 2026-12-03, contract 1.62.0): each item says who
/// and what it is about without opening it, opens what it is about, and can be snoozed; promises also by customer.

// ── Needs attention ─────────────────────────────────────────────────────────

class AdminInboxScreen extends ConsumerStatefulWidget {
  const AdminInboxScreen({super.key});

  @override
  ConsumerState<AdminInboxScreen> createState() => _AdminInboxScreenState();
}

class _AdminInboxScreenState extends ConsumerState<AdminInboxScreen> {
  String _status = 'open';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminInboxTitle,
      anyOf: const [Perm.inboxView],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
          child: SegmentedButton<String>(
            key: const Key('admin-inbox-status'),
            segments: [
              ButtonSegment(value: 'open', label: Text(l.adminInboxOpen), icon: const Icon(Icons.inbox_rounded)),
              ButtonSegment(value: 'snoozed', label: Text(l.adminInboxSnoozed), icon: const Icon(Icons.snooze_rounded)),
            ],
            selected: {_status},
            onSelectionChanged: (v) => setState(() => _status = v.first),
          ),
        ),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => adminRefresh(ref, adminInboxProvider(_status)),
            child: AdminBody<List<InboxRow>>(
              value: ref.watch(adminInboxProvider(_status)),
              onRetry: () => ref.invalidate(adminInboxProvider(_status)),
              builder: (rows) => [
                if (rows.isEmpty)
                  EmptyState(
                    key: const Key('admin-inbox-empty'),
                    icon: _status == 'open' ? Icons.task_alt_rounded : Icons.snooze_rounded,
                    title: _status == 'open' ? l.adminInboxEmpty : l.adminInboxNoneSnoozed,
                    body: '',
                  )
                else
                  RowsCard(children: [for (final r in rows) InboxTile(r: r, status: _status)]),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

/// "Karim · BRL01 — Rahim (C-1042), ৳2,000 due 20 Nov, broke 3 times": the context of an item in one line.
String inboxContextLine(AppLocalizations l, Fmt f, StaffLabeler who, InboxRow r) => [
      // FR-M-164 (contract 1.106.0): a promise item says who recorded it, and who follows it up when that is someone
      // else; older items have only the staff member.
      if (r.hasMaker) l.adminPromiseMadeBy(who(r.makerId, r.makerName, code: r.makerBranchCode)),
      if (r.followUpByOther) l.adminPromiseFollowUpBy(who(r.staffId, r.staffName, code: r.staffBranchCode))
      else if (!r.hasMaker && (r.staffId != null || r.staffName != null)) who(r.staffId, r.staffName, code: r.staffBranchCode),
      ?r.customer,
      if (r.amountPoisha != null && r.date != null)
        l.adminInboxDue(f.money(r.amountPoisha!), f.date(r.date!))
      else if (r.amountPoisha != null)
        f.money(r.amountPoisha!),
      if (r.breakCount != null && r.breakCount! > 0) l.adminBrokeTimes(f.num(r.breakCount!)),
      ?r.text,
    ].join(' · ');

Color inboxColor(BuildContext context, InboxRow r) {
  final sem = context.semanticColors;
  return switch (r.rank) { 0 || 1 => sem.danger.fg, 2 => sem.warning.fg, _ => sem.info.fg };
}

String severityLabel(AppLocalizations l, String s) => switch (s) {
      'critical' => l.adminSeverityCritical,
      'high' => l.adminSeverityHigh,
      'medium' => l.adminSeverityMedium,
      _ => l.adminSeverityLow,
    };

class InboxTile extends ConsumerWidget {
  const InboxTile({super.key, required this.r, required this.status});
  final InboxRow r;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final context0 = inboxContextLine(l, f, ref.watch(adminStaffLabelProvider), r);
    return ListTile(
      key: Key('admin-inbox-${r.id}'),
      minVerticalPadding: Space.s8,
      leading: Icon(r.rank <= 1 ? Icons.priority_high_rounded : Icons.info_outline_rounded, color: inboxColor(context, r), semanticLabel: severityLabel(l, r.severity)),
      title: Text(r.title),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (context0.isNotEmpty) Text(context0, key: Key('admin-inbox-context-${r.id}'), style: t.bodyMedium!.copyWith(color: cs.onSurface)),
        if (r.summary.isNotEmpty && r.summary != r.title) Text(r.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
        if (r.createdAt != null) Text(f.dateTime(r.createdAt!), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
      ]),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => InboxSheet(r: r, status: status)),
    );
  }
}

/// One item: what, about whom, the amount and the break count, then "open", snooze and "mark handled".
class InboxSheet extends ConsumerWidget {
  const InboxSheet({super.key, required this.r, required this.status});
  final InboxRow r;
  final String status;

  Future<void> _snooze(BuildContext context, WidgetRef ref, SnoozeFor s) async {
    final l = AppLocalizations.of(context);
    final clock = ref.read(clockProvider);
    final until = snoozeUntil(s, clock.nowUtc(), clock.businessDate());
    final nav = Navigator.of(context);
    if (await runDecision(context, ref, () => ref.read(adminOpsServiceProvider).snoozeInbox(r.id, until), done: l.adminInboxSnoozedUntil(ref.read(fmtProvider).dateTime(until)))) {
      ref.invalidate(adminInboxProvider('open'));
      ref.invalidate(adminInboxProvider('snoozed'));
      if (nav.canPop()) nav.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final who = ref.watch(adminStaffLabelProvider);
    final route = inboxRoute(r);
    return SafeArea(
      child: SingleChildScrollView(
        key: Key('admin-inbox-sheet-${r.id}'),
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(r.rank <= 1 ? Icons.priority_high_rounded : Icons.info_outline_rounded, color: inboxColor(context, r)),
            const SizedBox(width: Space.s8),
            Expanded(child: Text(r.title, style: t.titleLarge)),
          ]),
          if (r.summary.isNotEmpty && r.summary != r.title) ...[
            const SizedBox(height: Space.s8),
            Text(r.summary, style: t.bodyLarge),
          ],
          const SizedBox(height: Space.s12),
          AppCard(
            child: Column(children: [
              KeyValueRow(label: l.adminSeverity, value: Text(severityLabel(l, r.severity), style: TextStyle(color: inboxColor(context, r)))),
              if (r.hasMaker) KeyValueRow(key: const Key('admin-inbox-maker'), label: l.adminPromiseMakerLabel, value: Text(who(r.makerId, r.makerName, code: r.makerBranchCode))),
              if (r.staffId != null || r.staffName != null)
                KeyValueRow(label: r.hasMaker ? l.adminPromiseFollowUpLabel : l.adminStaffTitle, value: Text(who(r.staffId, r.staffName, code: r.staffBranchCode))),
              if (r.customer != null) KeyValueRow(label: l.adminCustomer, value: Text(r.customer!)),
              if (r.amountPoisha != null) KeyValueRow(label: l.adminPromisedAmount, value: Text(f.money(r.amountPoisha!))),
              if (r.date != null) KeyValueRow(label: l.adminPromisedDate, value: Text(f.date(r.date!, withYear: true))),
              if (r.breakCount != null) KeyValueRow(label: l.adminBreakCount, value: Text(l.adminBrokeTimes(f.num(r.breakCount!)))),
              if (r.createdAt != null) KeyValueRow(label: l.adminRaisedAt, value: Text(f.dateTime(r.createdAt!))),
            ]),
          ),
          const SizedBox(height: Space.s12),
          if (route != null)
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                key: const Key('admin-inbox-open'),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(r.customerId != null ? l.adminOpenCustomer : (r.staffId != null ? l.adminOpenStaff : l.adminOpenItem)),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(route);
                },
              ),
            ),
          if (r.customerId != null && r.staffId != null) ...[
            const SizedBox(height: Space.s8),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                key: const Key('admin-inbox-open-staff'),
                icon: const Icon(Icons.badge_rounded),
                label: Text(l.adminOpenStaff),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/admin/staff/${r.staffId}');
                },
              ),
            ),
          ],
          if (status == 'open') ...[
            SectionHeader(l.adminSnooze),
            Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
              for (final (s, label) in [(SnoozeFor.hour, l.adminSnoozeHour), (SnoozeFor.tomorrow, l.adminSnoozeTomorrow), (SnoozeFor.threeDays, l.adminSnoozeThreeDays)])
                ActionChip(
                  key: Key('admin-snooze-${s.name}'),
                  avatar: const Icon(Icons.snooze_rounded, size: 18),
                  label: Text(label),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: () => _snooze(context, ref, s),
                ),
            ]),
          ],
          const SizedBox(height: Space.s16),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              key: Key('admin-inbox-resolve-${r.id}'),
              icon: const Icon(Icons.done_rounded),
              label: Text(l.adminInboxResolve),
              onPressed: () async {
                final nav = Navigator.of(context);
                final ok = await askDecision(context, title: l.adminInboxResolve, details: [r.title, if (r.summary.isNotEmpty && r.summary != r.title) r.summary], confirmLabel: l.adminInboxResolve);
                if (ok == null || !context.mounted) return;
                if (await runDecision(context, ref, () => ref.read(adminOpsServiceProvider).resolveInbox(r.id), done: l.adminInboxResolved)) {
                  ref.invalidate(adminInboxProvider(status));
                  if (nav.canPop()) nav.pop();
                }
              },
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Promises ────────────────────────────────────────────────────────────────

/// Promises: broken without follow-up and due today; with report.view also "by customer" — who keeps breaking in
/// the last 30 days, how often in all, and with which staff.
class AdminPromisesScreen extends ConsumerStatefulWidget {
  const AdminPromisesScreen({super.key});

  @override
  ConsumerState<AdminPromisesScreen> createState() => _AdminPromisesScreenState();
}

class _AdminPromisesScreenState extends ConsumerState<AdminPromisesScreen> {
  bool _byCustomer = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canReport = ref.watch(accessProvider).can(Perm.reportView);
    final byCustomer = _byCustomer && canReport;
    return AdminGate(
      title: l.adminPromisesTitle,
      anyOf: const [Perm.promiseView],
      builder: (context) => Column(children: [
        if (canReport)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
            child: SegmentedButton<bool>(
              key: const Key('admin-promises-view'),
              segments: [
                ButtonSegment(value: false, label: Text(l.adminPromisesToday), icon: const Icon(Icons.today_rounded)),
                ButtonSegment(value: true, label: Text(l.adminPromisesByCustomer), icon: const Icon(Icons.groups_rounded)),
              ],
              selected: {byCustomer},
              onSelectionChanged: (v) => setState(() => _byCustomer = v.first),
            ),
          ),
        Expanded(child: byCustomer ? const _ByCustomer() : const _TodayPromises()),
      ]),
    );
  }
}

class _TodayPromises extends ConsumerWidget {
  const _TodayPromises();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final who = ref.watch(adminStaffLabelProvider);
    Widget tile(PromiseRow p, {bool broken = false}) => ListTile(
      key: Key('admin-promise-${p.id}'),
      title: Text(p.customerName),
      subtitle: Text(
        [
          // FR-M-164 (owner report 2026-12-16): who made it. It used to label the assignee's id with the maker's name,
          // and the staff directory's name for that id won, so an office promise read as the assignee's.
          if (p.makerId != null || p.byName.isNotEmpty) l.adminPromiseMadeBy(p.makerId != null ? who(p.makerId, p.byName, code: p.makerBranchCode) : p.byName),
          f.date(p.promisedDate),
          if (p.paidPoisha > 0) l.adminPaidTowards(f.money(p.paidPoisha)),
          if (p.attempt > 1) l.adminAttempt(f.num(p.attempt)),
          if (p.breakCount != null && p.breakCount! > 0) l.adminBrokeTimes(f.num(p.breakCount!)),
        ].join(' · '),
      ),
      trailing: Text(f.money(p.amountPoisha), style: TextStyle(color: broken ? context.statusColors.of(AppStatus.overdue).fg : null)),
      onTap: p.customerId.isEmpty ? null : () => context.push('/customers/${p.customerId}'),
    );
    return PullToRefresh(
      onRefresh: () => adminRefresh(ref, adminPromisesProvider),
      child: AdminBody(
        value: ref.watch(adminPromisesProvider),
        onRetry: () => ref.invalidate(adminPromisesProvider),
        builder: (d) => [
          SectionHeader(l.adminBrokenNoFollowUp, count: f.num(d.brokenNoFollowUp.length), color: context.statusColors.of(AppStatus.overdue).fg),
          if (d.brokenNoFollowUp.isEmpty) emptyLine(l.adminNothingHere) else RowsCard(children: [for (final p in d.brokenNoFollowUp) tile(p, broken: true)]),
          SectionHeader(l.adminPromisesDue, count: f.num(d.dueToday.length)),
          if (d.dueToday.isEmpty) emptyLine(l.adminNothingHere) else RowsCard(children: [for (final p in d.dueToday) tile(p)]),
        ],
      ),
    );
  }
}

class _ByCustomer extends ConsumerWidget {
  const _ByCustomer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final who = ref.watch(adminStaffLabelProvider);
    final overdue = context.statusColors.of(AppStatus.overdue).fg;
    return PullToRefresh(
      onRefresh: () => adminRefresh(ref, adminBrokenByCustomerProvider),
      child: AdminBody<BrokenReport>(
        value: ref.watch(adminBrokenByCustomerProvider),
        onRetry: () => ref.invalidate(adminBrokenByCustomerProvider),
        builder: (r) => [
          AppCard(
            key: const Key('admin-broken-totals'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.adminBrokenPeriod(f.date(r.from), f.date(r.to)), style: t.titleSmall),
              const SizedBox(height: Space.s8),
              Text(l.adminBrokenTotals(f.num(r.customers), f.num(r.broken), f.num(r.partiallyKept)), style: t.bodyLarge),
              const SizedBox(height: Space.s4),
              Text(l.adminBrokenNotBalance, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
            ]),
          ),
          SectionHeader(l.adminPromisesByCustomer, count: f.num(r.items.length)),
          if (r.items.isEmpty)
            emptyLine(l.adminNothingHere, key: const Key('admin-broken-empty'))
          else
            RowsCard(children: [
              for (final c in r.items)
                ListTile(
                  key: Key('admin-broken-${c.customerId}'),
                  minVerticalPadding: Space.s8,
                  leading: CircleAvatar(
                    backgroundColor: context.semanticColors.danger.bg,
                    child: Text(f.num(c.total), style: t.titleSmall!.copyWith(color: overdue)),
                  ),
                  title: Text(c.customerCode.isEmpty ? c.customerName : '${c.customerName} (${c.customerCode})'),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text([
                      l.adminBrokenCounts(f.num(c.broken), f.num(c.partiallyKept)),
                      if (c.breakCountAllTime != null) l.adminBrokenAllTime(f.num(c.breakCountAllTime!)),
                      l.adminLastPromise(f.date(c.lastDate)),
                    ].join(' · ')),
                    if (c.staff.isNotEmpty)
                      Text(
                        [for (final s in c.staff) s.count > 0 ? '${who(s.id, s.name, code: s.branchCode)} (${f.num(s.count)})' : who(s.id, s.name, code: s.branchCode)].join(', '),
                        style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                      ),
                  ]),
                  isThreeLine: c.staff.isNotEmpty,
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(f.money(c.promisedPoisha), style: t.titleSmall),
                    if (c.paidPoisha > 0) Text(l.adminPaidTowards(f.money(c.paidPoisha)), style: t.bodySmall),
                  ]),
                  onTap: c.customerId.isEmpty ? null : () => context.push('/customers/${c.customerId}'),
                ),
            ]),
          if (r.truncated) emptyLine(l.adminBrokenTruncated),
        ],
      ),
    );
  }
}

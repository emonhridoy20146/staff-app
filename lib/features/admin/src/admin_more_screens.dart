import 'package:flutter/services.dart';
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
import 'admin_domain.dart';
import 'admin_more_data.dart';
import 'admin_more_domain.dart';
import 'admin_ops_screens.dart';
import 'admin_widgets.dart';

/// Admin phase 3 (FR-M-100): HR per staff member, HR data quality, feature flags, settings, notices, audit, the
/// ERP link. Online only (ADR-M55).

KeyValueRow kv(String label, String value, {Key? key}) => KeyValueRow(key: key, label: label, value: Text(value));

// ── HR per staff member ─────────────────────────────────────────────────────

/// One staff member's month as the ERP has it: attendance (payable and deducted days), payslip and advance, and
/// the ERP target. Each part shows only with its key. These are the ERP's own figures, never recomputed.
class AdminStaffHrScreen extends ConsumerStatefulWidget {
  const AdminStaffHrScreen({super.key, required this.userId, this.name});
  final String userId;
  final String? name;

  @override
  ConsumerState<AdminStaffHrScreen> createState() => _AdminStaffHrScreenState();
}

class _AdminStaffHrScreenState extends ConsumerState<AdminStaffHrScreen> {
  late String _month = ref.read(clockProvider).businessDate().substring(0, 7);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final thisMonth = ref.read(clockProvider).businessDate().substring(0, 7);
    final ask = (userId: widget.userId, month: _month);
    return AdminGate(
      title: widget.name ?? l.adminHrTitle,
      anyOf: const [Perm.attendanceView, Perm.payrollView, Perm.targetView],
      builder: (context) => Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(key: const Key('admin-month-prev'), tooltip: l.adminPrevMonth, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() => _month = shiftMonth(_month, -1))),
          Text(f.month(_month), key: const Key('admin-month'), style: Theme.of(context).textTheme.titleSmall),
          IconButton(
            key: const Key('admin-month-next'),
            tooltip: l.adminNextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: _month.compareTo(thisMonth) >= 0 ? null : () => setState(() => _month = shiftMonth(_month, 1)),
          ),
        ]),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => ref.refresh(adminStaffHrProvider(ask).future),
            child: AdminBody<StaffHr>(
              value: ref.watch(adminStaffHrProvider(ask)),
              onRetry: () => ref.invalidate(adminStaffHrProvider(ask)),
              builder: (hr) {
                final s = hr.attendance?.summary;
                final pay = hr.payslips?.first;
                final adv = hr.payslips?.advances;
                final perf = hr.performance;
                return [
                  Text(l.adminHrErpNote, style: Theme.of(context).textTheme.bodyMedium),
                  if (hr.attendance != null) ...[
                    SectionHeader(l.adminHrAttendance),
                    AppCard(
                      key: const Key('admin-hr-attendance'),
                      child: s == null
                          ? Text(l.adminNothingHere)
                          : Column(children: [
                              if (s.payableDays != null) kv(l.adminHrPayable, f.dec(s.payableDays!)),
                              kv(l.adminHrDeducted, f.dec(s.deductionDays)),
                              kv(l.adminPresent, f.dec(s.presentDays)),
                              kv(l.adminAbsent, f.dec(s.absentDays)),
                              kv(l.adminLate, '${f.dec(s.smallLates)} / ${f.dec(s.bigLates)}'),
                              if (hr.attendance!.source.name != 'erp') Text(l.adminHrLocal, style: Theme.of(context).textTheme.bodySmall),
                            ]),
                    ),
                  ],
                  if (hr.payslips != null) ...[
                    SectionHeader(l.adminHrPayslip),
                    AppCard(
                      key: const Key('admin-hr-payslip'),
                      child: pay == null
                          ? Text(l.adminHrNoPayslip)
                          : Column(children: [
                              kv(l.adminHrGross, f.money(pay.grossPoisha)),
                              kv(l.adminHrDeductions, f.money(pay.deductions.appliedPoisha)),
                              kv(l.adminHrNet, f.money(pay.netPoisha), key: const Key('admin-hr-net')),
                              kv(l.adminHrPaid, f.money(pay.paidPoisha)),
                              if (pay.unpaidPoisha > 0) kv(l.adminHrUnpaid, f.money(pay.unpaidPoisha)),
                              kv(l.adminDayStatus, pay.status == 'finalized' ? l.adminHrFinal : l.adminHrDraft),
                            ]),
                    ),
                    if (adv != null && adv.outstandingPoisha > 0) ...[
                      const SizedBox(height: Space.s8),
                      AppCard(child: kv(l.adminHrAdvance, f.money(adv.outstandingPoisha))),
                    ],
                  ],
                  if (perf != null) ...[
                    SectionHeader(l.adminHrTarget),
                    AppCard(
                      key: const Key('admin-hr-target'),
                      child: Column(children: [
                        if (perf.collectionTargetPoisha != null) kv(l.adminHrCollectionTarget, f.money(perf.collectionTargetPoisha!)),
                        kv(l.adminHrCollected, f.money(perf.collectionsPoisha) + (perf.collectionAchievementPct == null ? '' : ' (${f.dec(perf.collectionAchievementPct!)}%)')),
                        if (perf.salesTargetPoisha != null) kv(l.adminHrSalesTarget, f.money(perf.salesTargetPoisha!)),
                        kv(l.adminHrSales, f.money(perf.salesPoisha) + (perf.salesAchievementPct == null ? '' : ' (${f.dec(perf.salesAchievementPct!)}%)')),
                      ]),
                    ),
                  ],
                  if (hr.attendance == null && hr.payslips == null && perf == null) emptyLine(l.adminNothingHere),
                ];
              },
            ),
          ),
        ),
      ]),
    );
  }
}

/// HR data quality: staff with no ERP employee (their attendance waits) and attendance the ERP refused.
class AdminHrQualityScreen extends ConsumerWidget {
  const AdminHrQualityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    return AdminGate(
      title: l.adminHrQualityTitle,
      anyOf: const [Perm.reportView],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminHrQualityProvider.future),
        child: AdminBody<HrQuality>(
          value: ref.watch(adminHrQualityProvider),
          onRetry: () => ref.invalidate(adminHrQualityProvider),
          builder: (q) => [
            if (!q.hrSync) InfoBanner(icon: Icons.link_off_rounded, tone: BannerTone.info, text: l.adminHrSyncOff),
            SectionHeader(l.adminHrUnlinked, count: f.num(q.unlinked.length)),
            if (q.unlinked.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(children: [
                for (final u in q.unlinked)
                  ListTile(
                    title: Text(u.name),
                    subtitle: Text([u.code, l.adminHrWaiting(f.num(u.waiting)), if (u.oldest != null) l.adminSince(f.date(u.oldest!))].join(' · ')),
                  ),
              ]),
            SectionHeader(l.adminHrProblems, count: f.num(q.problems.length)),
            if (q.problems.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(children: [
                for (final p in q.problems) ListTile(title: Text('${f.date(p.date)} · ${p.code}'), subtitle: Text([p.kind, p.message].where((s) => s.isNotEmpty).join(' · '))),
              ]),
          ],
        ),
      ),
    );
  }
}

// ── Flags and settings ──────────────────────────────────────────────────────

/// Feature flags (flag.manage): the default of each, switched with a reason after a confirmation. Branch-level
/// values are shown as counts and left as they are (admin-web edits them).
class AdminFlagsScreen extends ConsumerWidget {
  const AdminFlagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    return AdminGate(
      title: l.adminFlagsTitle,
      anyOf: const [Perm.flagManage],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminFlagsProvider.future),
        child: AdminBody<List<FlagRow>>(
          value: ref.watch(adminFlagsProvider),
          onRetry: () => ref.invalidate(adminFlagsProvider),
          builder: (flags) => [
            Text(l.adminFlagsNote, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Space.s8),
            RowsCard(children: [
              for (final flag in flags)
                SwitchListTile(
                  key: Key('admin-flag-${flag.key}'),
                  title: Text(flag.key),
                  subtitle: Text([
                    ?flag.description,
                    if (flag.branchesOff > 0) l.adminFlagBranchesOff(f.num(flag.branchesOff)),
                    if (flag.branchesOn > 0) l.adminFlagBranchesOn(f.num(flag.branchesOn)),
                    if (flag.locked) l.adminFlagLocked(flag.lockedReason!),
                  ].join(' · ')),
                  value: flag.defaultEnabled,
                  onChanged: flag.locked
                      ? null
                      : (on) async {
                          final reason = await askDecision(
                            context,
                            title: on ? l.adminFlagTurnOn(flag.key) : l.adminFlagTurnOff(flag.key),
                            details: [l.adminFlagEveryone],
                            confirmLabel: on ? l.adminOn : l.adminOff,
                            reasonRequired: true,
                            danger: !on,
                          );
                          if (reason == null || !context.mounted) return;
                          if (await runDecision(context, ref, () => ref.read(adminMoreServiceProvider).setFlag(flag, on: on, reason: reason), done: l.adminSaved)) {
                            ref.invalidate(adminFlagsProvider);
                          }
                        },
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// The organisation settings, read only on the phone (settings.manage). Changes stay on admin-web, where every
/// setting has its own form and validation.
class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminSettingsTitle,
      anyOf: const [Perm.settingsManage],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminSettingsProvider.future),
        child: AdminBody<List<(String, String)>>(
          value: ref.watch(adminSettingsProvider),
          onRetry: () => ref.invalidate(adminSettingsProvider),
          builder: (rows) => [
            InfoBanner(icon: Icons.computer_rounded, tone: BannerTone.info, text: l.adminSettingsReadOnly),
            const SizedBox(height: Space.s8),
            RowsCard(children: [
              for (final (k, v) in rows) ListTile(key: Key('admin-setting-$k'), dense: false, title: Text(k), subtitle: Text(v)),
            ]),
          ],
        ),
      ),
    );
  }
}

// ── Notices ─────────────────────────────────────────────────────────────────

class AdminNoticesScreen extends ConsumerWidget {
  const AdminNoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final scaffold = AdminGate(
      title: l.adminNoticesTitle,
      anyOf: const [Perm.notificationBroadcast],
      actions: [
        IconButton(key: const Key('admin-notice-new'), tooltip: l.adminNoticeNew, icon: const Icon(Icons.add_rounded), onPressed: () => context.push('/admin/notices/new')),
      ],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminNoticesProvider.future),
        child: AdminBody<List<NoticeRow>>(
          value: ref.watch(adminNoticesProvider),
          onRetry: () => ref.invalidate(adminNoticesProvider),
          builder: (rows) => [
            SizedBox(
              height: 48,
              child: FilledButton.icon(key: const Key('admin-notice-compose'), onPressed: () => context.push('/admin/notices/new'), icon: const Icon(Icons.campaign_rounded), label: Text(l.adminNoticeNew)),
            ),
            const SizedBox(height: Space.s12),
            if (rows.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(children: [
                for (final n in rows)
                  ListTile(
                    key: Key('admin-notice-${n.id}'),
                    title: Text(n.title),
                    subtitle: Text([
                      if (n.createdAt != null) f.dateTime(n.createdAt!),
                      n.byName,
                      if (n.requireAck) l.adminNoticeRead(f.num(n.ackCount), f.num(n.recipientCount)) else l.adminStaffCount(f.num(n.recipientCount)),
                    ].where((s) => s.isNotEmpty).join(' · ')),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(Uri(path: '/admin/notices/${n.id}', queryParameters: {'title': n.title}).toString()),
                  ),
              ]),
          ],
        ),
      ),
    );
    return scaffold;
  }
}

/// Who a notice went to; not read first.
class AdminNoticeRecipientsScreen extends ConsumerWidget {
  const AdminNoticeRecipientsScreen({super.key, required this.id, this.title});
  final String id;
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final sem = context.semanticColors;
    return AdminGate(
      title: title ?? l.adminNoticesTitle,
      anyOf: const [Perm.notificationBroadcast],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminRecipientsProvider(id).future),
        child: AdminBody<List<RecipientRow>>(
          value: ref.watch(adminRecipientsProvider(id)),
          onRetry: () => ref.invalidate(adminRecipientsProvider(id)),
          builder: (rows) => [
            Text(l.adminNoticeRead(f.num(rows.where((r) => r.acked).length), f.num(rows.length)), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: Space.s8),
            RowsCard(children: [
              for (final r in rows)
                ListTile(
                  key: Key('admin-recipient-${r.userId}'),
                  leading: Icon(r.acked ? Icons.done_all_rounded : Icons.schedule_rounded, color: r.acked ? sem.success.fg : sem.warning.fg),
                  title: Text(r.name),
                  subtitle: Text(r.acked ? l.adminNoticeReadAt(r.ackedAt == null ? '' : f.dateTime(r.ackedAt!)) : l.adminNoticeNotRead),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Write and send a notice to everyone in scope. Bangla is required; English falls back to it.
class AdminNoticeComposeScreen extends ConsumerStatefulWidget {
  const AdminNoticeComposeScreen({super.key});

  @override
  ConsumerState<AdminNoticeComposeScreen> createState() => _AdminNoticeComposeScreenState();
}

class _AdminNoticeComposeScreenState extends ConsumerState<AdminNoticeComposeScreen> {
  final _titleBn = TextEditingController();
  final _bodyBn = TextEditingController();
  final _titleEn = TextEditingController();
  final _bodyEn = TextEditingController();
  bool _ack = false;
  bool _busy = false;
  bool _error = false;

  @override
  void dispose() {
    for (final c in [_titleBn, _bodyBn, _titleEn, _bodyEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final draft = noticeDraft(titleBn: _titleBn.text, bodyBn: _bodyBn.text, titleEn: _titleEn.text, bodyEn: _bodyEn.text);
    if (draft == null) {
      setState(() => _error = true);
      return;
    }
    final ok = await askDecision(context, title: l.adminNoticeSendTitle, details: [draft.title['bn'] as String, l.adminNoticeEveryone], confirmLabel: l.adminNoticeSend);
    if (ok == null || !mounted) return;
    setState(() => _busy = true);
    final sent = await runDecision(context, ref, () => ref.read(adminMoreServiceProvider).sendNotice(title: draft.title, body: draft.body, requireAck: _ack), done: l.adminNoticeSent);
    if (!mounted) return;
    setState(() => _busy = false);
    if (sent) {
      ref.invalidate(adminNoticesProvider);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/admin/notices');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    InputDecoration deco(String label, {bool required = false}) =>
        InputDecoration(labelText: label, border: const OutlineInputBorder(), errorText: required && _error ? l.adminNoticeRequired : null);
    return AdminGate(
      title: l.adminNoticeNew,
      anyOf: const [Perm.notificationBroadcast],
      builder: (context) => ListView(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
        children: [
          TextField(key: const Key('admin-notice-title-bn'), controller: _titleBn, enabled: !_busy, decoration: deco(l.adminNoticeTitleBn, required: true)),
          const SizedBox(height: Space.s12),
          TextField(key: const Key('admin-notice-body-bn'), controller: _bodyBn, enabled: !_busy, minLines: 3, maxLines: 8, decoration: deco(l.adminNoticeBodyBn, required: true)),
          const SizedBox(height: Space.s12),
          TextField(key: const Key('admin-notice-title-en'), controller: _titleEn, enabled: !_busy, decoration: deco(l.adminNoticeTitleEn)),
          const SizedBox(height: Space.s12),
          TextField(key: const Key('admin-notice-body-en'), controller: _bodyEn, enabled: !_busy, minLines: 2, maxLines: 6, decoration: deco(l.adminNoticeBodyEn)),
          SwitchListTile(key: const Key('admin-notice-ack'), contentPadding: EdgeInsets.zero, title: Text(l.adminNoticeAck), value: _ack, onChanged: _busy ? null : (v) => setState(() => _ack = v)),
          Text(l.adminNoticeEveryone, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: Space.s16),
          SizedBox(height: 48, child: FilledButton(key: const Key('admin-notice-send'), onPressed: _busy ? null : _send, child: Text(l.adminNoticeSend))),
        ],
      ),
    );
  }
}

// ── Audit ───────────────────────────────────────────────────────────────────

class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  late String _date = ref.read(clockProvider).businessDate();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    return AdminGate(
      title: l.adminAuditTitle,
      anyOf: const [Perm.auditView],
      builder: (context) => Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(key: const Key('admin-day-prev'), tooltip: l.adminPrevDay, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() => _date = shiftDate(_date, -1))),
          Text(f.date(_date, withYear: true), style: Theme.of(context).textTheme.titleSmall),
          IconButton(
            key: const Key('admin-day-next'),
            tooltip: l.adminNextDay,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: _date.compareTo(today) >= 0 ? null : () => setState(() => _date = shiftDate(_date, 1)),
          ),
        ]),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => ref.refresh(adminAuditProvider(_date).future),
            child: AdminBody<List<AuditRow>>(
              value: ref.watch(adminAuditProvider(_date)),
              onRetry: () => ref.invalidate(adminAuditProvider(_date)),
              builder: (rows) => [
                if (rows.isEmpty)
                  emptyLine(l.adminNothingHere)
                else
                  RowsCard(children: [
                    for (final a in rows)
                      ListTile(
                        key: Key('admin-audit-${a.id}'),
                        title: Text(a.action),
                        subtitle: Text([if (a.at != null) f.time(a.at!), a.actorName, '${a.entity} ${a.entityId}'.trim(), ?a.reason].where((s) => s.isNotEmpty).join(' · ')),
                      ),
                  ]),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

// ── System ──────────────────────────────────────────────────────────────────

/// The ERP link (mode, last success, what waits or failed), "sync from ERP now" (erp.sync, queued at once), and each
/// phone's sync with the stuck ones first.
class AdminSystemScreen extends ConsumerWidget {
  const AdminSystemScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final a = ref.watch(accessProvider);
    final sem = context.semanticColors;
    return AdminGate(
      title: l.adminSystemTitle,
      anyOf: const [Perm.erpSync, Perm.reportView],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminSystemProvider.future),
        child: AdminBody<SystemState>(
          value: ref.watch(adminSystemProvider),
          onRetry: () => ref.invalidate(adminSystemProvider),
          builder: (s) => [
            AppCard(
              key: const Key('admin-erp-card'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(s.erp.healthy ? Icons.cloud_done_rounded : Icons.cloud_off_rounded, color: s.erp.healthy ? sem.success.fg : sem.danger.fg),
                  const SizedBox(width: Space.s8),
                  Expanded(child: Text(s.erp.healthy ? l.adminErpOk : l.adminErpTrouble, style: Theme.of(context).textTheme.titleSmall)),
                ]),
                const SizedBox(height: Space.s8),
                kv(l.adminErpMode, s.erp.mode ?? '—'),
                kv(l.adminLastSync, s.erp.lastSuccessAt == null ? '—' : f.dateTime(s.erp.lastSuccessAt!)),
                kv(l.adminErpWaiting, f.num(s.erp.outboxPending)),
                if (s.erp.outboxFailed > 0) kv(l.adminErpFailedLabel, f.num(s.erp.outboxFailed)),
                if (s.erp.failures > 0) kv(l.adminErpFailures, f.num(s.erp.failures)),
              ]),
            ),
            if (a.can(Perm.erpSync)) ...[
              const SizedBox(height: Space.s8),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('admin-erp-sync'),
                  icon: const Icon(Icons.sync_rounded),
                  label: Text(l.adminErpSyncNow),
                  onPressed: () async {
                    final ok = await askDecision(context, title: l.adminErpSyncNow, details: [l.adminErpSyncNote], confirmLabel: l.adminErpSyncNow);
                    if (ok == null || !context.mounted) return;
                    if (await runDecision(context, ref, () => ref.read(adminMoreServiceProvider).erpSyncNow(), done: l.adminErpSyncQueued)) ref.invalidate(adminSystemProvider);
                  },
                ),
              ),
            ],
            SectionHeader(l.adminPhonesSync, count: f.num(s.phones.length)),
            if (s.phones.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(children: [
                for (final p in s.phones)
                  ListTile(
                    leading: Icon(p.lastError != null ? Icons.error_outline_rounded : Icons.phone_android_rounded, color: p.lastError != null ? sem.danger.fg : null),
                    title: Text(p.userName),
                    subtitle: Text([
                      if (p.lastSeenAt != null) f.dateTime(p.lastSeenAt!),
                      if (p.pending > 0) l.adminPendingItems(f.num(p.pending)),
                      ?p.appVersion,
                      ?p.lastError,
                    ].join(' · ')),
                  ),
              ]),
          ],
        ),
      ),
    );
  }
}

// ── Staff account actions (used on the staff page) ──────────────────────────

/// Deactivate / activate, reset password (user.manage), each after a confirmation that names the person.
class StaffAccountActions extends ConsumerWidget {
  const StaffAccountActions({super.key, required this.userId, required this.name, required this.active, required this.onChanged});
  final String userId;
  final String name;
  final bool active;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final svc = ref.read(adminMoreServiceProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          key: const Key('admin-reset-password'),
          icon: const Icon(Icons.password_rounded),
          label: Text(l.adminResetPassword),
          onPressed: () async {
            final ok = await askDecision(context, title: l.adminResetPassword, details: [name, l.adminResetNote], confirmLabel: l.adminResetPassword, danger: true);
            if (ok == null || !context.mounted) return;
            final (pw, failure) = await svc.resetPassword(userId);
            if (!context.mounted) return;
            if (failure != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(adminActionFailureText(l, failure))));
              return;
            }
            await showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(l.adminTempPassword),
                content: SelectableText(pw ?? '—', key: const Key('admin-temp-password'), style: Theme.of(c).textTheme.headlineSmall),
                actions: [
                  TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: pw ?? '')), child: Text(l.adminCopy)),
                  FilledButton(onPressed: () => Navigator.of(c).pop(), child: Text(l.actionDone)),
                ],
              ),
            );
          },
        ),
      ),
      const SizedBox(height: Space.s8),
      SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          key: Key(active ? 'admin-deactivate' : 'admin-activate'),
          icon: Icon(active ? Icons.person_off_rounded : Icons.person_add_alt_rounded),
          label: Text(active ? l.adminDeactivate : l.adminActivate),
          onPressed: () async {
            final reason = await askDecision(context, title: active ? l.adminDeactivate : l.adminActivate, details: [name, if (active) l.adminDeactivateNote], confirmLabel: active ? l.adminDeactivate : l.adminActivate, reasonRequired: active, danger: active);
            if (reason == null || !context.mounted) return;
            if (await runDecision(context, ref, () => svc.setUserActive(userId, active: !active, reason: active ? reason : null), done: l.adminSaved)) onChanged();
          },
        ),
      ),
    ]);
  }
}

/// "Unbind" on one phone row of the staff page (device.manage), with a reason.
Future<void> unbindDevice(BuildContext context, WidgetRef ref, {required String deviceId, required String name, required String model, required VoidCallback onDone}) async {
  final l = AppLocalizations.of(context);
  final reason = await askDecision(context, title: l.adminUnbind, details: [name, model, l.adminUnbindNote], confirmLabel: l.adminUnbind, reasonRequired: true, danger: true);
  if (reason == null || !context.mounted) return;
  if (await runDecision(context, ref, () => ref.read(adminMoreServiceProvider).unbindDevice(deviceId, reason), done: l.adminSaved)) onDone();
}

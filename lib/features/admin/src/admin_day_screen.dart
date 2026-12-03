import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/busy.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_widgets.dart';

String dayStatusLabel(AppLocalizations l, String status) => switch (status) {
      'on_duty' => l.dutyOn,
      'on_break' => l.dutyOnBreak,
      'off_duty' => l.dutyOff,
      'present' => l.attOverridePresent,
      'late' => l.attOverrideLate,
      'absent' => l.attOverrideAbsent,
      'leave' => l.attOverrideLeave,
      'holiday' => l.attOverrideHoliday,
      'weekly_off' => l.attOverrideWeeklyOff,
      'not_started' => l.adminGroupNotStarted,
      _ => status,
    };

String overrideStatusLabel(AppLocalizations l, OverrideStatus s) => switch (s) {
      OverrideStatus.absent => l.attOverrideAbsent,
      OverrideStatus.present => l.attOverridePresent,
      OverrideStatus.halfDay => l.attOverrideHalfDay,
      OverrideStatus.leave => l.attOverrideLeave,
      OverrideStatus.holiday => l.attOverrideHoliday,
      OverrideStatus.weeklyOff => l.attOverrideWeeklyOff,
      OverrideStatus.auto => l.adminOverrideRemove,
    };

/// [raw] null is a change's "from" when no override was in force: the day as recorded.
String overrideRawLabel(AppLocalizations l, String? raw) {
  if (raw == null) return l.adminOverrideAsRecorded;
  final s = overrideStatusOf(raw);
  return s == null ? raw : overrideStatusLabel(l, s);
}

/// Why the server refused an override, in words (contract 1.60.0 errors).
String overrideFailureText(AppLocalizations l, AdminFailure f) => switch ((f.error, f.rule)) {
      (AdminError.offline, _) => l.adminOfflineAction,
      (AdminError.server, _) => l.adminServerAction,
      (AdminError.refused, 'FUTURE_DATE') => l.adminRuleFutureDate,
      (AdminError.refused, 'CANNOT_OVERRIDE_OWN_ATTENDANCE') => l.adminRuleOwnDay,
      (AdminError.refused, 'LOCKED') => l.adminRuleLocked,
      _ => adminErrorText(l, f),
    };

/// One staff member's day (FR-M-098): the recorded punches and minutes, the override in force with its ERP
/// state and every change, and — for a holder of `attendance.override` (FR-ATT-017) — the form that changes the
/// day with a required reason. The change is sent at once (online only, never queued) after a confirmation that
/// names the person, the date and the new status; the screen shows the server's day only after it answered.
class AdminDayScreen extends ConsumerStatefulWidget {
  const AdminDayScreen({super.key, required this.userId, required this.date, this.name});
  final String userId;
  final String date;
  final String? name;

  @override
  ConsumerState<AdminDayScreen> createState() => _AdminDayScreenState();
}

/// Owner request 2026-12-03: any earlier day is reached by the arrows (never a later one than today), so a past day
/// can be changed with a reason without going back to the board; a viewer without `attendance.override` is told why
/// there is no form.
class _AdminDayScreenState extends ConsumerState<AdminDayScreen> {
  late String _date = widget.date;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final access = ref.watch(accessProvider);
    final today = ref.read(clockProvider).businessDate();
    final ask = (userId: widget.userId, date: _date);
    final who = widget.name ?? widget.userId;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(ref.watch(adminStaffLabelProvider)(widget.userId, widget.name))),
      body: !access.can(Perm.attendanceView) && !access.can(Perm.attendanceOverride)
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s8),
                child: Row(children: [
                  IconButton(
                    key: const Key('admin-day-prev'),
                    tooltip: l.adminPrevDay,
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => setState(() => _date = shiftDate(_date, -1)),
                  ),
                  Expanded(
                    child: Text(
                      _date == today ? l.adminTodayDate(f.date(_date)) : f.date(_date, withYear: true),
                      key: const Key('admin-day-date'),
                      style: t.titleSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    key: const Key('admin-day-next'),
                    tooltip: l.adminNextDay,
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: _date.compareTo(today) >= 0 ? null : () => setState(() => _date = shiftDate(_date, 1)),
                  ),
                ]),
              ),
              Expanded(
                child: PullToRefresh(
                  onRefresh: () => adminRefresh(ref, adminDayProvider(ask)),
                  child: AdminBody<AdminDay>(
                    value: ref.watch(adminDayProvider(ask)),
                    onRetry: () => ref.invalidate(adminDayProvider(ask)),
                    builder: (d) => [
                      _DayCard(day: d),
                      if (d.override != null || d.history.isNotEmpty) ...[
                        const SizedBox(height: Space.cardGap),
                        _OverrideCard(day: d),
                      ],
                      if (d.erpCorrection != null) ...[
                        const SizedBox(height: Space.cardGap),
                        _ErpCorrectionCard(c: d.erpCorrection!),
                      ],
                      SectionHeader(l.adminOverrideTitle),
                      if (access.can(Perm.attendanceOverride)) ...[
                        OverrideForm(key: ValueKey('override-$_date'), day: d, name: who),
                        const SizedBox(height: Space.s8),
                        Text(l.adminOverrideAnyDay, style: t.bodySmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ] else
                        InfoBanner(key: const Key('admin-override-missing'), icon: Icons.lock_outline_rounded, tone: BannerTone.info, text: l.adminOverrideMissing),
                    ],
                  ),
                ),
              ),
            ]),
    );
  }
}

class _DayCard extends ConsumerWidget {
  const _DayCard({required this.day});
  final AdminDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    return AppCard(
      key: const Key('admin-day-card'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        KeyValueRow(label: l.adminDayStatus, value: Text(dayStatusLabel(l, day.status))),
        KeyValueRow(label: l.adminFirstInLabel, value: Text(timeOrDash(f, day.firstIn))),
        KeyValueRow(label: l.adminLastOutLabel, value: Text(timeOrDash(f, day.lastOut))),
        KeyValueRow(label: l.adminDutyTime, value: Text(f.minutes(day.dutyMin))),
        KeyValueRow(label: l.adminBreakTime, value: Text(f.minutes(day.breakMin))),
        if (day.isLate) KeyValueRow(label: l.adminLate, value: Text(f.minutes(day.lateMin))),
        if (day.halfDay) KeyValueRow(label: l.attOverrideHalfDay, value: const Text('✓')),
        if (day.overtimeMin > 0) KeyValueRow(label: l.adminOvertime, value: Text(f.minutes(day.overtimeMin))),
        if (day.gpsOffMin != null) KeyValueRow(label: l.adminTrackGpsOff, value: Text(f.minutes(day.gpsOffMin!))),
        if (day.silentMin != null) KeyValueRow(label: l.adminTrackLost, value: Text(f.minutes(day.silentMin!))),
      ]),
    );
  }
}

class _OverrideCard extends ConsumerWidget {
  const _OverrideCard({required this.day});
  final AdminDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final o = day.override;
    final erp = day.erpSync;
    return AppCard(
      key: const Key('admin-override-card'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (o != null) ...[
          // 1.63.0: a day corrected by an ERP user says so ("ERP: name"), apart from an admin's change in FOS.
          if (o.fromErp) ...[
            ErpSourceBadge(name: o.byName),
            const SizedBox(height: Space.s4),
          ],
          Text(o.fromErp ? l.attOverrideStatusErp(overrideRawLabel(l, o.rawStatus)) : l.attOverrideStatus(overrideRawLabel(l, o.rawStatus)), style: t.titleSmall),
          Text(l.attOverrideReason(o.reason)),
          Text(l.attOverrideBy(o.byName, o.at == null ? '' : f.dateTime(o.at!)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ],
        if (erp != null) ...[
          const SizedBox(height: Space.s4),
          Text(l.adminErpSyncState(erpSyncLabel(l, erp.state)) + (erp.message != null ? ' · ${erp.message}' : ''), style: t.bodySmall),
        ],
        if (day.history.isNotEmpty) ...[
          const Divider(height: Space.s24),
          Text(l.adminOverrideHistory, style: t.labelLarge),
          for (final c in day.history.reversed)
            Padding(
              padding: const EdgeInsets.only(top: Space.s4),
              child: Text(
                '${c.at == null ? '' : f.dateTime(c.at!)} · ${c.fromErp ? l.adminErpSource(c.byName) : c.byName}: ${overrideRawLabel(l, c.from)} → ${overrideRawLabel(l, c.to)} · ${c.reason}',
                style: t.bodySmall,
              ),
            ),
        ],
      ]),
    );
  }
}

/// What an ERP user corrected on this day in the ERP (1.63.0): the status FOS made of it, the ERP's times, the
/// reason, who and when. FOS keeps its own punches as evidence (the card above).
class _ErpCorrectionCard extends ConsumerWidget {
  const _ErpCorrectionCard({required this.c});
  final ErpCorrection c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      key: const Key('admin-erp-correction'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ErpSourceBadge(name: c.byName),
        const SizedBox(height: Space.s4),
        Text(l.adminErpCorrectionTitle, style: t.titleSmall),
        if (c.status != null) KeyValueRow(label: l.adminDayStatus, value: Text(overrideRawLabel(l, c.status))),
        if (c.firstIn != null) KeyValueRow(label: l.adminFirstInLabel, value: Text(f.time(c.firstIn!))),
        if (c.lastOut != null) KeyValueRow(label: l.adminLastOutLabel, value: Text(f.time(c.lastOut!))),
        if (c.reason.trim().isNotEmpty) Text(l.attOverrideReason(c.reason.trim())),
        if (c.at != null) Text(f.dateTime(c.at!), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
      ]),
    );
  }
}

String erpSyncLabel(AppLocalizations l, String state) => switch (state) {
      'pending' => l.adminPendingInErp,
      'synced' => l.adminErpSynced,
      'refused' => l.adminErpRefused,
      _ => state,
    };

/// The override form: one status, a reason of at least five letters, a confirmation, then the server.
class OverrideForm extends ConsumerStatefulWidget {
  const OverrideForm({super.key, required this.day, required this.name});
  final AdminDay day;
  final String name;

  @override
  ConsumerState<OverrideForm> createState() => _OverrideFormState();
}

class _OverrideFormState extends ConsumerState<OverrideForm> {
  OverrideStatus? _status;
  final _reason = TextEditingController();
  bool _busy = false;
  bool _showReasonError = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final status = _status;
    if (status == null) return;
    if (!overrideReasonValid(_reason.text)) {
      setState(() => _showReasonError = true);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.adminOverrideConfirmTitle(widget.name, f.date(widget.day.date, withYear: true))),
        content: Text(l.adminOverrideConfirmBody(overrideStatusLabel(l, status), _reason.text.trim())),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(l.actionCancel)),
          FilledButton(key: const Key('admin-override-confirm'), onPressed: () => Navigator.of(c).pop(true), child: Text(l.adminOverrideSave)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final (day, failure) = await ref.read(adminServiceProvider).overrideDay(userId: widget.day.userId, date: widget.day.date, status: status, reason: _reason.text);
    if (!mounted) return;
    setState(() => _busy = false);
    final messenger = ScaffoldMessenger.of(context);
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(overrideFailureText(l, failure))));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(status == OverrideStatus.auto ? l.adminOverrideRemoved : l.adminOverrideSaved)));
    _reason.clear();
    setState(() => _status = null);
    ref.invalidate(adminDayProvider((userId: widget.day.userId, date: widget.day.date)));
    ref.invalidate(adminBoardProvider(widget.day.date));
    ref.invalidate(adminStaffMonthProvider((userId: widget.day.userId, month: widget.day.date.substring(0, 7))));
    if (day != null) ref.invalidate(adminDashboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final today = ref.read(clockProvider).businessDate();
    final online = ref.watch(adminOnlineProvider);
    if (!overrideDateAllowed(widget.day.date, today)) {
      return InfoBanner(icon: Icons.event_busy_rounded, tone: BannerTone.info, text: l.adminRuleFutureDate);
    }
    final choices = [
      ...OverrideStatus.values.where((s) => s != OverrideStatus.auto),
      if (widget.day.override != null) OverrideStatus.auto,
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.adminOverrideHint, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
      const SizedBox(height: Space.s8),
      Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
        for (final s in choices)
          ChoiceChip(
            key: Key('admin-override-${overrideStatusKey(s)}'),
            label: Text(overrideStatusLabel(l, s)),
            selected: _status == s,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: _busy ? null : (on) => setState(() => _status = on ? s : null),
          ),
      ]),
      const SizedBox(height: Space.s12),
      TextField(
        key: const Key('admin-override-reason'),
        controller: _reason,
        enabled: !_busy,
        maxLength: overrideReasonMax,
        minLines: 2,
        maxLines: 4,
        onChanged: (_) {
          if (_showReasonError) setState(() => _showReasonError = !overrideReasonValid(_reason.text));
        },
        decoration: InputDecoration(
          labelText: l.adminOverrideReason,
          errorText: _showReasonError ? l.adminOverrideReasonError : null,
          border: const OutlineInputBorder(),
        ),
      ),
      if (!online)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s8),
          child: InfoBanner(icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.adminNoInternetBanner),
        ),
      SizedBox(
        height: 48,
        child: FilledButton(
          key: const Key('admin-override-save'),
          onPressed: _status == null || _busy ? null : _save,
          child: BusyLabel(busy: _busy, label: l.adminOverrideSave),
        ),
      ),
    ]);
  }
}

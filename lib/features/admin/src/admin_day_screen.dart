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

String overrideRawLabel(AppLocalizations l, String? raw) {
  final s = overrideStatusOf(raw);
  return s == null ? (raw ?? '—') : overrideStatusLabel(l, s);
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
class AdminDayScreen extends ConsumerWidget {
  const AdminDayScreen({super.key, required this.userId, required this.date, this.name});
  final String userId;
  final String date;
  final String? name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final access = ref.watch(accessProvider);
    final ask = (userId: userId, date: date);
    final who = name ?? userId;
    return Scaffold(
      appBar: AppBar(title: Text(who)),
      body: !access.can(Perm.attendanceView) && !access.can(Perm.attendanceOverride)
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : PullToRefresh(
              onRefresh: () => ref.refresh(adminDayProvider(ask).future),
              child: AdminBody<AdminDay>(
                value: ref.watch(adminDayProvider(ask)),
                onRetry: () => ref.invalidate(adminDayProvider(ask)),
                builder: (d) => [
                  Text(f.date(date, withYear: true), style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: Space.s8),
                  _DayCard(day: d),
                  if (d.override != null || d.history.isNotEmpty) ...[
                    const SizedBox(height: Space.cardGap),
                    _OverrideCard(day: d),
                  ],
                  if (access.can(Perm.attendanceOverride)) ...[
                    SectionHeader(l.adminOverrideTitle),
                    OverrideForm(day: d, name: who),
                  ],
                ],
              ),
            ),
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
          Text(l.attOverrideStatus(overrideRawLabel(l, o.rawStatus)), style: t.titleSmall),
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
                '${c.at == null ? '' : f.dateTime(c.at!)} · ${c.byName}: ${overrideRawLabel(l, c.from)} → ${overrideRawLabel(l, c.to)} · ${c.reason}',
                style: t.bodySmall,
              ),
            ),
        ],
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

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart';
import 'admin_data.dart' show adminStaffLabelProvider;
import 'admin_domain.dart' show AdminResult;
import 'admin_ops_domain.dart' show TargetRow;
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_tasks_domain.dart' show ymdOfDay;
import 'admin_user_target_data.dart';
import 'admin_user_target_domain.dart';
import 'admin_widgets.dart';

/// One staff member's daily field target (FR-M-139, contract 1.10.0, target.view), opened from the daily tab of
/// Targets: what is in force today (personal or the branch default, or a day off), the branch default, a change set
/// for a later day, and every personal change newest first. With `target.manage`: "Set target" (amount in taka from
/// the money keypad, visits, a start day of today or later from the app clock, a reason) and "Use the branch
/// default", each confirmed first naming the person, the amount and the visits. Online only (ADR-M55). Not the monthly
/// ERP target of the other tab.
class AdminUserTargetScreen extends ConsumerWidget {
  const AdminUserTargetScreen({super.key, required this.userId, this.name});
  final String userId;
  final String? name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminUTargetTitle,
      anyOf: const [Perm.targetView],
      // Watched inside the gate: nothing is asked without the key.
      builder: (context) => _UserTargetBody(userId: userId, name: name ?? userId, value: ref.watch(adminUserTargetProvider(userId))),
    );
  }
}

/// "৳5,000 · 25 visits" of a target.
String targetLine(AppLocalizations l, Fmt f, int amountPoisha, double visits) => l.adminUTargetLine(f.money(amountPoisha), f.dec(visits));

class _UserTargetBody extends ConsumerWidget {
  const _UserTargetBody({required this.userId, required this.name, required this.value});
  final String userId;
  final String name;
  final AsyncValue<AdminResult<UserTargetView>> value;

  Future<void> _clear(BuildContext context, WidgetRef ref, UserTargetView v) async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    final reason = await askDecision(
      context,
      title: l.adminUTargetClearTitle,
      details: [
        name,
        if (v.defaultAmountPoisha != null && v.defaultVisits != null) l.adminUTargetBranchDefault(targetLine(l, f, v.defaultAmountPoisha!, v.defaultVisits!)),
        l.adminUTargetFromDate(f.date(today)),
      ],
      confirmLabel: l.adminUTargetClear,
      reasonRequired: true,
      reasonLabel: l.adminUTargetReason,
      reasonError: l.adminUTargetReasonError,
      reasonValid: targetReasonValid,
      reasonMax: maxTargetReason,
    );
    if (reason == null || !context.mounted) return;
    await runDecision(context, ref, () async => (await ref.read(adminUserTargetServiceProvider).clear(userId, reason: reason)).$2, done: l.adminUTargetCleared);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final today = ref.read(clockProvider).businessDate();
    final manage = ref.watch(accessProvider).can(Perm.targetManage);
    return PullToRefresh(
      onRefresh: () => adminRefresh(ref, adminUserTargetProvider(userId)),
      child: AdminBody<UserTargetView>(
        value: value,
        onRetry: () => ref.invalidate(adminUserTargetProvider(userId)),
        builder: (v) {
          final now = v.today;
          final ahead = v.aheadOf(today);
          return [
            AppCard(
              key: const Key('admin-utarget-current'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ref.watch(adminStaffLabelProvider)(userId, name), style: t.titleMedium),
                const SizedBox(height: Space.s8),
                KeyValueRow(
                  label: l.adminUTargetToday,
                  value: Text(
                    now == null ? '—' : (!now.workingDay ? l.adminDayOff : targetLine(l, f, now.amountPoisha, now.visits)),
                    key: const Key('admin-utarget-today'),
                  ),
                ),
                if (now != null && now.workingDay) KeyValueRow(label: l.adminUTargetSource, value: _SourceMark(personal: now.personal)),
                if (v.defaultAmountPoisha != null && v.defaultVisits != null)
                  Text(l.adminUTargetBranchDefault(targetLine(l, f, v.defaultAmountPoisha!, v.defaultVisits!)), key: const Key('admin-utarget-default'), style: t.bodyMedium),
              ]),
            ),
            if (ahead != null) ...[
              const SizedBox(height: Space.s8),
              InfoBanner(
                key: const Key('admin-utarget-ahead'),
                icon: Icons.event_rounded,
                tone: BannerTone.info,
                text: ahead.cleared
                    ? l.adminUTargetAheadCleared(f.date(ahead.effectiveFrom))
                    : l.adminUTargetAheadSet(f.date(ahead.effectiveFrom), targetLine(l, f, ahead.amountPoisha ?? 0, ahead.visits ?? 0)),
              ),
            ],
            if (manage) ...[
              const SizedBox(height: Space.s12),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  key: const Key('admin-utarget-set'),
                  icon: const Icon(Icons.flag_rounded),
                  label: Text(l.adminUTargetSet),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (c) => Padding(
                      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
                      child: _SetTargetSheet(userId: userId, name: name, current: now),
                    ),
                  ),
                ),
              ),
              // Back to the branch default: only when a personal target is in force or set for a later day.
              if ((now?.personal ?? false) || (ahead != null && !ahead.cleared)) ...[
                const SizedBox(height: Space.s8),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('admin-utarget-clear'),
                    icon: const Icon(Icons.undo_rounded),
                    label: Text(l.adminUTargetClear),
                    onPressed: () => _clear(context, ref, v),
                  ),
                ),
              ],
            ],
            SectionHeader(l.adminUTargetHistory),
            if (v.history.isEmpty)
              emptyLine(l.adminUTargetNoHistory, key: const Key('admin-utarget-history-empty'))
            else
              RowsCard(children: [
                for (final (i, c) in v.history.indexed)
                  ListTile(
                    key: Key('admin-utarget-h-$i'),
                    leading: Icon(c.cleared ? Icons.undo_rounded : Icons.flag_rounded),
                    title: Text(c.cleared ? l.adminUTargetHistCleared : targetLine(l, f, c.amountPoisha ?? 0, c.visits ?? 0)),
                    subtitle: Text([
                      [l.adminUTargetFromDate(f.date(c.effectiveFrom)), if (c.isAhead(today)) l.adminUTargetLater].join(' · '),
                      [c.setByName, if (c.setAt != null) f.dateTime(c.setAt!)].where((s) => s.isNotEmpty).join(' · '),
                      if (c.reason.isNotEmpty) c.reason,
                    ].where((s) => s.isNotEmpty).join('\n')),
                  ),
              ]),
          ];
        },
      ),
    );
  }
}

/// Personal or the branch default, as icon + word.
class _SourceMark extends StatelessWidget {
  const _SourceMark({required this.personal});
  final bool personal;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tone = personal ? context.semanticColors.info : StatusStyle(fg: Theme.of(context).colorScheme.onSurfaceVariant, bg: Theme.of(context).colorScheme.surfaceContainerHigh);
    return Container(
      key: const Key('admin-utarget-source'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: tone.bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(personal ? Icons.person_rounded : Icons.store_rounded, size: 14, color: tone.fg),
        const SizedBox(width: Space.s4),
        Flexible(child: Text(personal ? l.adminTargetPersonal : l.adminTargetBranch, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: tone.fg, height: 1.2))),
      ]),
    );
  }
}

/// Set a personal daily target: amount (money keypad, taka), visits, the start day (today or later) and a reason.
class _SetTargetSheet extends ConsumerStatefulWidget {
  const _SetTargetSheet({required this.userId, required this.name, required this.current});
  final String userId;
  final String name;
  final TargetRow? current;

  @override
  ConsumerState<_SetTargetSheet> createState() => _SetTargetSheetState();
}

class _SetTargetSheetState extends ConsumerState<_SetTargetSheet> {
  late final _amount = TextEditingController(text: widget.current == null || !widget.current!.workingDay ? '' : takaInput(widget.current!.amountPoisha));
  late final _visits = TextEditingController(text: widget.current == null || !widget.current!.workingDay ? '' : visitsInput(widget.current!.visits));
  final _reason = TextEditingController();

  /// The start day; null = today (not sent, the server's default).
  String? _from;
  TargetFormError? _error;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _visits.dispose();
    _reason.dispose();
    super.dispose();
  }

  String _today() => ref.read(clockProvider).businessDate();

  Future<void> _pickFrom() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: parseBusinessDate(_from != null && _from!.compareTo(today) >= 0 ? _from! : today),
      firstDate: parseBusinessDate(today),
      lastDate: parseBusinessDate(shiftBusinessDate(today, 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        final d = ymdOfDay(picked);
        _from = d == today ? null : d;
        if (_error == TargetFormError.fromPast) _error = null;
      });
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final today = _today();
    final form = checkTargetForm(amount: _amount.text, visits: _visits.text, from: _from, today: today, reason: _reason.text);
    setState(() => _error = form.error);
    if (form.error != null) return;
    final reason = _reason.text.trim();
    final ok = await askDecision(
      context,
      title: l.adminUTargetSetTitle(widget.name),
      details: [
        l.adminUTargetConfirmLine(f.money(form.amountPoisha), f.dec(form.visits)),
        l.adminUTargetFromDate(f.date(_from ?? today)),
        l.adminMoveReasonLine(reason),
      ],
      confirmLabel: l.actionSave,
    );
    if (ok == null || !mounted) return;
    setState(() => _busy = true);
    final sent = await runDecision(
      context,
      ref,
      () async => (await ref.read(adminUserTargetServiceProvider).set(widget.userId, amountPoisha: form.amountPoisha, visits: form.visits, effectiveFrom: _from, reason: reason)).$2,
      done: l.adminUTargetSaved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (sent) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final keypad = [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.,]'))];
    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('admin-utarget-sheet'),
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.adminUTargetSet, style: t.titleLarge),
          Text(widget.name, style: t.bodyMedium),
          const SizedBox(height: Space.s16),
          TextField(
            key: const Key('admin-utarget-amount'),
            controller: _amount,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: keypad,
            onChanged: (_) {
              if (_error == TargetFormError.amount) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: l.adminUTargetAmount,
              prefixText: '৳ ',
              border: const OutlineInputBorder(),
              errorText: _error == TargetFormError.amount ? l.adminUTargetAmountError : null,
            ),
          ),
          const SizedBox(height: Space.s12),
          TextField(
            key: const Key('admin-utarget-visits'),
            controller: _visits,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'))],
            onChanged: (_) {
              if (_error == TargetFormError.visits) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: l.adminUTargetVisits,
              border: const OutlineInputBorder(),
              errorText: _error == TargetFormError.visits ? l.adminUTargetVisitsError(f.num(maxTargetVisits)) : null,
            ),
          ),
          const SizedBox(height: Space.s12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              key: const Key('admin-utarget-from'),
              minTileHeight: 56,
              leading: const Icon(Icons.event_rounded),
              title: Text(_from == null ? l.adminUTargetFromToday(f.date(_today())) : f.date(_from!, withYear: true)),
              subtitle: Text(
                _error == TargetFormError.fromPast ? l.adminUTargetFromPast : l.adminUTargetFromLabel,
                style: _error == TargetFormError.fromPast ? TextStyle(color: cs.error) : null,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              enabled: !_busy,
              onTap: _pickFrom,
            ),
          ),
          const SizedBox(height: Space.s12),
          TextField(
            key: const Key('admin-utarget-reason'),
            controller: _reason,
            enabled: !_busy,
            maxLength: maxTargetReason,
            onChanged: (_) {
              if (_error == TargetFormError.reason) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: l.adminUTargetReason,
              border: const OutlineInputBorder(),
              errorText: _error == TargetFormError.reason ? l.adminUTargetReasonError : null,
            ),
          ),
          const SizedBox(height: Space.s8),
          SizedBox(height: 48, child: FilledButton(key: const Key('admin-utarget-save'), onPressed: _busy ? null : _save, child: Text(l.actionSave))),
        ]),
      ),
    );
  }
}

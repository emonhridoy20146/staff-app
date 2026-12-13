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
import 'admin_widgets.dart';

String boardGroupLabel(AppLocalizations l, BoardGroup g) => switch (g) {
      BoardGroup.onDuty => l.dutyOn,
      BoardGroup.onBreak => l.dutyOnBreak,
      BoardGroup.late => l.adminLate,
      BoardGroup.notStarted => l.adminGroupNotStarted,
      BoardGroup.absent => l.adminAbsent,
      BoardGroup.leave => l.adminOnLeave,
      BoardGroup.off => l.adminGroupOff,
      BoardGroup.done => l.adminGroupDone,
    };

Color? boardGroupColor(BuildContext context, BoardGroup g) {
  final sem = context.semanticColors;
  return switch (g) {
    BoardGroup.onDuty || BoardGroup.done => sem.success.fg,
    BoardGroup.onBreak || BoardGroup.late => sem.warning.fg,
    BoardGroup.absent => context.statusColors.of(AppStatus.overdue).fg,
    BoardGroup.notStarted => sem.danger.fg,
    _ => sem.info.fg,
  };
}

/// Attendance board (FR-M-098, `GET /attendance/days`, attendance.view): everyone's day of one Dhaka date,
/// grouped (on duty, on break, late, not started, absent, leave, off, done), today by default; earlier days by
/// the arrows. A tap opens the day, where a holder of `attendance.override` can change it. "Month summary" opens the
/// month of the date on screen (FR-M-137).
class AdminAttendanceScreen extends ConsumerStatefulWidget {
  const AdminAttendanceScreen({super.key, this.date});
  final String? date;

  @override
  ConsumerState<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends ConsumerState<AdminAttendanceScreen> {
  late String _date = widget.date ?? ref.read(clockProvider).businessDate();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final allowed = ref.watch(accessProvider).can(Perm.attendanceView);
    final today = ref.read(clockProvider).businessDate();
    return Scaffold(
      appBar: AppBar(title: Text(l.adminBoardTitle)),
      body: !allowed
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s8),
                child: Row(children: [
                  IconButton(
                    key: const Key('admin-day-prev'),
                    tooltip: l.adminPrevDay,
                    onPressed: () => setState(() => _date = shiftDate(_date, -1)),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      _date == today ? l.adminTodayDate(f.date(_date)) : f.date(_date, withYear: true),
                      key: const Key('admin-board-date'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    key: const Key('admin-day-next'),
                    tooltip: l.adminNextDay,
                    onPressed: _date.compareTo(today) >= 0 ? null : () => setState(() => _date = shiftDate(_date, 1)),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ]),
              ),
              // FR-M-137: the month of the date on screen, one row per staff member.
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s4),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('admin-attsum-open'),
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: Text(l.adminAttSumOpen),
                    onPressed: () => context.push(Uri(path: '/admin/attendance/summary', queryParameters: {'month': _date.substring(0, 7)}).toString()),
                  ),
                ),
              ),
              Expanded(
                child: PullToRefresh(
                  onRefresh: () => adminRefresh(ref, adminBoardProvider(_date)),
                  child: AdminBody<Board>(
                    value: ref.watch(adminBoardProvider(_date)),
                    onRetry: () => ref.invalidate(adminBoardProvider(_date)),
                    builder: (b) => _board(context, b),
                  ),
                ),
              ),
            ]),
    );
  }

  List<Widget> _board(BuildContext context, Board b) {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    if (b.days.isEmpty) return [EmptyState(key: const Key('admin-board-empty'), icon: Icons.event_busy_rounded, title: l.adminBoardEmpty, body: '')];
    final groups = groupBoard(b.days, b.names);
    return [
      for (final e in groups.entries) ...[
        SectionHeader(boardGroupLabel(l, e.key), count: f.num(e.value.length), color: boardGroupColor(context, e.key)),
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < e.value.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
              _DayTile(day: e.value[i], name: b.names[e.value[i].userId] ?? e.value[i].userId),
            ],
          ]),
        ),
      ],
    ];
  }
}

class _DayTile extends ConsumerWidget {
  const _DayTile({required this.day, required this.name});
  final AdminDay day;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final lines = [
      if (day.firstIn != null) l.adminFirstIn(f.time(day.firstIn!)),
      if (day.lastOut != null) l.adminLastOut(f.time(day.lastOut!)),
      if (day.isLate) l.adminLateBy(f.minutes(day.lateMin)),
      if (day.halfDay) l.attOverrideHalfDay,
      if (day.override != null) l.attOverrideBadge,
    ];
    return ListTile(
      key: Key('admin-board-${day.userId}'),
      minVerticalPadding: Space.s8,
      title: Text(ref.watch(adminStaffLabelProvider)(day.userId, name)),
      subtitle: lines.isEmpty ? null : Text(lines.join(' · ')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push(Uri(path: '/admin/attendance/${day.userId}/${day.date}', queryParameters: {'name': name}).toString()),
    );
  }
}

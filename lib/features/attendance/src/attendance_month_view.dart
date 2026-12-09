import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'attendance_data.dart';
import 'attendance_domain.dart';
import 'late_widgets.dart';
import 'override_widgets.dart';

/// The month on the attendance screen (FR-M-107, owner request 2026-12-09; field-api FR-ATT-019, contract 1.79.0):
/// a month switcher (arrows or a sideways swipe), the month's late summary without the rule text, and every date of
/// the month: in, out, breaks, late, and absent / leave / holiday / weekly off. Dates still to come are muted.
/// The days come from this phone's database and the month's cache, so a month fetched once shows offline; when the
/// fetch fails it says "অফলাইন — শেষ আপডেট …".
class MonthSection extends ConsumerWidget {
  const MonthSection({super.key, required this.month, required this.onMonth, this.selectedDay, this.dayKey, this.today});

  /// `YYYY-MM` shown.
  final String month;

  /// Switch to another month (arrows, swipe).
  final ValueChanged<String> onMonth;

  /// FR-M-093: the day a tapped notification opened; marked, and [dayKey] lets the screen scroll to it.
  final String? selectedDay;
  final GlobalKey? dayKey;

  /// Today's day as this phone knows it (events not yet synced included); wins over the stored row of today.
  final AttendanceDay? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final businessDate = ref.watch(clockProvider).businessDate();
    final current = businessDate.substring(0, 7);
    // One month ahead at most: its holidays and weekly off days are known, nothing else is.
    final canNext = month.compareTo(shiftMonth(current, 1)) < 0;
    // The fetch runs while the month is shown; what it stores reaches the screen through the database.
    final refresh = ref.watch(attendanceMonthRefreshProvider(month));
    final view = ref.watch(attendanceMonthProvider(month));

    void prev() => onMonth(shiftMonth(month, -1));
    void next() {
      if (canNext) onMonth(shiftMonth(month, 1));
    }

    final header = Row(children: [
      IconButton(key: const Key('month-prev'), tooltip: l.monthPrev, onPressed: prev, icon: const Icon(Icons.chevron_left_rounded)),
      Expanded(
        child: Text(f.month(month), key: const Key('month-title'), style: t.titleMedium, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      IconButton(key: const Key('month-next'), tooltip: l.monthNext, onPressed: canNext ? next : null, icon: const Icon(Icons.chevron_right_rounded)),
    ]);

    final children = <Widget>[header];
    if (view == null) {
      children.add(const Padding(padding: EdgeInsets.all(Space.s32), child: Center(child: CircularProgressIndicator())));
    } else if (!view.exempt) {
      // Offline (or the server failed): say how old the month on screen is.
      final offline = refresh.hasValue && refresh.value == false;
      if (offline) {
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: Space.s8),
          child: Row(key: const Key('month-stale'), crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: cs.onSurfaceVariant),
            const SizedBox(width: Space.s4),
            Expanded(
              child: Text(
                view.fetchedAt == null ? l.attMonthNotFetched : l.attMonthStale(f.dateTime(view.fetchedAt!)),
                style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ]),
        ));
      }
      final isFuture = month.compareTo(current) > 0;
      if (!isFuture) {
        children
          ..add(LateSummaryCard(view: view, showRule: false))
          ..add(const SizedBox(height: Space.s8))
          // FR-M-093: present days as the server counts them (`countedPresent`, admin overrides included).
          ..add(Text(l.attMonthPresent(f.dec(view.presentDays)), key: const Key('month-present'), style: t.titleSmall))
          ..add(const SizedBox(height: Space.s8));
      }
      final byDate = {for (final d in view.days) d.date: d};
      final entries = monthDates<MonthDay>(month, today: businessDate, days: byDate, upcoming: view.upcoming);
      children.add(Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            MonthDateTile(
              key: entries[i].date == selectedDay ? dayKey : null,
              entry: entries[i],
              today: entries[i].tense == DateTense.today ? today : null,
              makesAbsent: view.summary.absenceDates.contains(entries[i].date),
              selected: entries[i].date == selectedDay,
            ),
          ],
        ]),
      ));
    }

    // A sideways swipe anywhere on the month changes it, like the arrows.
    return GestureDetector(
      key: const Key('month-swipe'),
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -200) next();
        if (v > 200) prev();
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// One date of the month. Past days and today: the mark (present, late, absent, leave, holiday, weekly off …), late
/// by, and in / out / breaks in three fixed columns whose times never wrap. Dates still to come are muted and only
/// say what kind of day they will be.
class MonthDateTile extends ConsumerWidget {
  const MonthDateTile({super.key, required this.entry, this.today, this.makesAbsent = false, this.selected = false});
  final MonthDateEntry<MonthDay> entry;

  /// Today's day on this phone (only for today's row).
  final AttendanceDay? today;

  /// This small late completes a group of the month that counts as one absent day (FR-ATT-015).
  final bool makesAbsent;

  /// The day a tapped notification opened (FR-M-093).
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final now = ref.watch(minuteTickerProvider).value ?? ref.read(clockProvider).nowUtc();
    final future = entry.tense == DateTense.future;
    final isToday = entry.tense == DateTense.today;
    final row = entry.day?.row;
    final td = today;

    // Today: the phone's own events win once there is a work-in; before that the stored day (a holiday, leave …).
    final useLive = isToday && td != null && td.firstIn != null;
    final firstIn = useLive ? td.firstIn : row?.firstIn;
    final lastOut = useLive ? td.lastOut : row?.lastOut;
    final breakMin = useLive ? td.breakTotal(now).inMinutes : (row?.breakMin ?? 0);
    final breakCount = useLive ? td.breaks.length : _breakCount(row?.breaksJson);
    final lateMin = useLive ? td.lateMin : (row?.lateMin ?? 0);
    final kind = useLive ? td.lateKind : (entry.day?.kind ?? LateKind.none);
    final halfDay = useLive ? td.halfDay : (entry.day?.halfDay ?? false);
    final DayMark mark;
    if (future) {
      mark = plannedMark(entry.plannedKind);
    } else if (useLive) {
      mark = switch (td.status) {
        DayStatus.onDuty => DayMark.onDuty,
        DayStatus.onBreak => DayMark.onBreak,
        DayStatus.offDuty => DayMark.offDuty,
        DayStatus.notStarted => DayMark.notStarted,
      };
    } else if (row == null) {
      mark = isToday ? DayMark.notStarted : DayMark.noData;
    } else {
      mark = markOfStatus(row.status, lateKind: kind, halfDay: halfDay);
    }
    final late = !future && lateMin > 0 && kind != LateKind.none;
    final overBreakMin = row?.overBreakMin ?? 0;
    final overtimeMin = row?.overtimeMin ?? 0;
    // Today's override is already the first thing under the header.
    final override = future || isToday ? null : entry.day?.override;
    final muted = future ? cs.outline : null;
    final weekday = _weekdayName(l, weekdayOf(entry.date));

    return Container(
      key: Key('month-day-${entry.date}'),
      color: selected ? cs.secondaryContainer : (isToday ? cs.primaryContainer.withValues(alpha: 0.35) : (future ? cs.surfaceContainerLow : null)),
      constraints: const BoxConstraints(minHeight: Sizes.minTarget + Space.s8),
      padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
      child: Semantics(
        container: true,
        label: future ? l.attDayFutureLabel(f.date(entry.date), _markLabel(l, mark)) : null,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Date block: day number and weekday, fixed width; scales down instead of wrapping.
          SizedBox(
            width: 52,
            child: Column(children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(f.num(int.parse(entry.date.substring(8))), maxLines: 1, style: t.titleLarge!.copyWith(fontWeight: FontWeight.w700, color: muted)),
              ),
              FittedBox(fit: BoxFit.scaleDown, child: Text(weekday, maxLines: 1, style: t.labelSmall!.copyWith(color: muted ?? cs.onSurfaceVariant))),
            ]),
          ),
          const SizedBox(width: Space.s8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: Space.s8, runSpacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                _MarkChip(mark: mark, muted: future),
                if (isToday) Text(l.attMonthToday, key: const Key('month-today'), style: t.labelLarge!.copyWith(color: cs.primary, fontWeight: FontWeight.w700)),
                if (late) ...[
                  LateBadge(kind: kind),
                  _DayMark(key: const Key('day-mark-late'), text: lateText(l, f, lateMin: lateMin, kind: kind), tone: lateTone(context, kind)),
                ],
                // FR-M-051: the server's marks of the day: break over the limit and overtime (work on a day off).
                if (!future && overBreakMin > 0) _DayMark(key: const Key('day-mark-over_break'), text: l.attHubOverBreak(f.minutes(overBreakMin)), tone: context.semanticColors.warning),
                if (!future && overtimeMin > 0)
                  _DayMark(
                    key: const Key('day-mark-overtime'),
                    text: mark == DayMark.weeklyOff || mark == DayMark.holiday ? l.attHubOffDayWork(f.minutes(overtimeMin)) : l.attHubOvertime(f.minutes(overtimeMin)),
                    tone: context.semanticColors.success,
                  ),
              ]),
              if (!future && firstIn != null) ...[
                const SizedBox(height: Space.s4),
                Row(children: [
                  Expanded(child: _Cell(label: l.attColIn, value: f.time(firstIn), cellKey: 'in')),
                  Expanded(child: _Cell(label: l.attColOut, value: lastOut == null ? '—' : f.time(lastOut), cellKey: 'out')),
                  Expanded(
                    child: _Cell(
                      label: l.attColBreak,
                      value: breakCount > 1 ? l.attBreakCount(f.minutes(breakMin), f.num(breakCount)) : (breakCount == 0 && breakMin == 0 ? '—' : f.minutes(breakMin)),
                      cellKey: 'break',
                    ),
                  ),
                ]),
              ],
              if (makesAbsent) ...[
                const SizedBox(height: Space.s4),
                Text(l.lateMakesAbsent, key: const Key('late-makes-absent'), style: t.bodyMedium!.copyWith(color: context.semanticColors.danger.fg, fontWeight: FontWeight.w600)),
              ],
              if (override != null) ...[
                const SizedBox(height: Space.s4),
                OverrideNote(change: override),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

int _breakCount(String? json) {
  if (json == null) return 0;
  try {
    final v = jsonDecode(json);
    return v is List ? v.length : 0;
  } on FormatException {
    return 0;
  }
}

String _weekdayName(AppLocalizations l, int weekday) => switch (weekday) {
      DateTime.monday => l.weekdayMon,
      DateTime.tuesday => l.weekdayTue,
      DateTime.wednesday => l.weekdayWed,
      DateTime.thursday => l.weekdayThu,
      DateTime.friday => l.weekdayFri,
      DateTime.saturday => l.weekdaySat,
      _ => l.weekdaySun,
    };

String _markLabel(AppLocalizations l, DayMark m) => switch (m) {
      DayMark.present => l.attMarkPresent,
      DayMark.late => l.attMarkLate,
      DayMark.halfDay => l.attMarkHalfDay,
      DayMark.absent => l.attMarkAbsent,
      DayMark.leave => l.attMarkLeave,
      DayMark.holiday => l.attMarkHoliday,
      DayMark.weeklyOff => l.attMarkWeeklyOff,
      DayMark.onDuty => l.attHubStatusOnDuty,
      DayMark.onBreak => l.attHubStatusOnBreak,
      DayMark.offDuty => l.attHubStatusOffDuty,
      DayMark.notStarted => l.attHubStatusNotStarted,
      DayMark.noData => l.attMarkNoData,
      DayMark.upcoming => l.attMarkUpcoming,
    };

/// The day's mark: icon + word on its status colour (never colour alone). Muted for a date still to come.
class _MarkChip extends StatelessWidget {
  const _MarkChip({required this.mark, required this.muted});
  final DayMark mark;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final neutral = StatusStyle(fg: cs.onSurfaceVariant, bg: cs.surfaceContainerHigh);
    final (StatusStyle tone, IconData icon) = switch (mark) {
      DayMark.present => (sem.success, Icons.check_circle_rounded),
      DayMark.late => (sem.warning, Icons.schedule_rounded),
      DayMark.halfDay => (sem.danger, Icons.timelapse_rounded),
      DayMark.absent => (sem.danger, Icons.cancel_rounded),
      DayMark.leave => (sem.info, Icons.beach_access_rounded),
      DayMark.holiday => (sem.info, Icons.celebration_rounded),
      DayMark.weeklyOff => (neutral, Icons.weekend_rounded),
      DayMark.onDuty => (sem.success, Icons.work_rounded),
      DayMark.onBreak => (sem.warning, Icons.coffee_rounded),
      DayMark.offDuty => (StatusStyle(fg: cs.onPrimaryContainer, bg: cs.primaryContainer), Icons.event_available_rounded),
      DayMark.notStarted => (neutral, Icons.event_busy_rounded),
      DayMark.noData => (neutral, Icons.help_outline_rounded),
      DayMark.upcoming => (neutral, Icons.event_rounded),
    };
    final style = muted ? StatusStyle(fg: cs.outline, bg: cs.surfaceContainerHighest) : tone;
    return Container(
      key: Key('month-mark-${mark.name}'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: style.bg, borderRadius: Radii.brSm),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: style.fg),
        const SizedBox(width: Space.s4),
        Flexible(child: Text(_markLabel(l, mark), style: Theme.of(context).textTheme.labelLarge!.copyWith(color: style.fg, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// A label over a value (a time or a duration) that never wraps: it scales down to fit its column.
class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, required this.cellKey});
  final String label;
  final String value;
  final String cellKey;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: Space.s4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.labelSmall!.copyWith(color: cs.onSurfaceVariant)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, key: Key('month-cell-$cellKey'), maxLines: 1, softWrap: false, style: t.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

/// One small mark on a day row: late, break over the limit, overtime (FR-M-051). Words, not only colour.
class _DayMark extends StatelessWidget {
  const _DayMark({super.key, required this.text, required this.tone});
  final String text;
  final StatusStyle tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
        decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brSm),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge!.copyWith(color: tone.fg, fontWeight: FontWeight.w600)),
      );
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'attendance_data.dart';
import 'attendance_domain.dart';
import 'late_widgets.dart';
import 'override_widgets.dart';

/// My month (FR-M-087, contract 1.55.0): the month's days with their late and half-day marks and the late
/// summary. The days come from this phone's database (synced days), so the screen works offline; the summary
/// is fetched from GET /attendance/me/month when online and cached. A user who gives no attendance sees nothing.
class AttendanceMonthScreen extends ConsumerStatefulWidget {
  const AttendanceMonthScreen({super.key, this.month, this.day});

  /// `YYYY-MM`; the current Dhaka month when null.
  final String? month;

  /// `YYYY-MM-DD` to open (FR-M-093: a tapped "attendance changed" notification): its month is shown, the day is
  /// scrolled into view and marked.
  final String? day;

  @override
  ConsumerState<AttendanceMonthScreen> createState() => _AttendanceMonthScreenState();
}

class _AttendanceMonthScreenState extends ConsumerState<AttendanceMonthScreen> {
  late String _month = widget.month ?? widget.day?.substring(0, 7) ?? ref.read(clockProvider).businessDate().substring(0, 7);
  final _dayKey = GlobalKey();
  bool _scrolled = false;

  void _scrollToDay() {
    if (_scrolled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _dayKey.currentContext;
      if (c == null || !mounted) return;
      _scrolled = true;
      unawaited(Scrollable.ensureVisible(c, alignment: 0.3));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    if (!ref.watch(attendanceShownProvider)) {
      return Scaffold(
        appBar: AppBar(title: Text(l.attMonthTitle)),
        body: Padding(padding: const EdgeInsets.all(Space.screen), child: InfoBanner(icon: Icons.info_rounded, tone: BannerTone.info, text: l.attNotRequired)),
      );
    }
    final current = ref.watch(clockProvider).businessDate().substring(0, 7);
    // The fetch runs while the screen shows this month; what it stores reaches the screen through the database.
    ref.watch(attendanceMonthRefreshProvider(_month));
    final view = ref.watch(attendanceMonthProvider(_month));
    if (widget.day != null && view != null && view.days.any((d) => d.date == widget.day)) _scrollToDay();
    // FR-M-093 (owner request 2026-12-03): the day a tapped "attendance changed" push opened, in one sentence, pinned
    // above the list so scrolling to the day never hides it.
    final opened = widget.day == null ? null : view?.days.where((d) => d.date == widget.day).firstOrNull?.override;

    return Scaffold(
      appBar: AppBar(title: Text(l.attMonthTitle)),
      body: Column(children: [
        if (opened != null)
          Padding(padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0), child: OverrideSentence(date: widget.day!, change: opened)),
        Expanded(
          child: PullToRefresh(
        onRefresh: () => ref.refresh(attendanceMonthRefreshProvider(_month).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
          children: [
            Row(children: [
              IconButton(
                key: const Key('month-prev'),
                tooltip: l.monthPrev,
                onPressed: () => setState(() => _month = shiftMonth(_month, -1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(child: Text(f.month(_month), style: t.titleMedium, textAlign: TextAlign.center)),
              IconButton(
                key: const Key('month-next'),
                tooltip: l.monthNext,
                onPressed: _month.compareTo(current) >= 0 ? null : () => setState(() => _month = shiftMonth(_month, 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ]),
            const SizedBox(height: Space.s8),
            if (view == null)
              const Padding(padding: EdgeInsets.all(Space.s32), child: Center(child: CircularProgressIndicator()))
            else if (!view.exempt) ...[
              LateSummaryCard(view: view),
              const SizedBox(height: Space.s8),
              // FR-M-093: present days as the server counts them (`countedPresent`, admin overrides included).
              Text(l.attMonthPresent(f.dec(view.presentDays)), key: const Key('month-present'), style: t.titleSmall),
              if (view.fromServer && view.fetchedAt != null && ref.watch(attendanceMonthRefreshProvider(_month)).value == false) ...[
                const SizedBox(height: Space.s4),
                Text(l.monthSavedAt(f.dateTime(view.fetchedAt!)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
              ],
              const SizedBox(height: Space.s16),
              if (view.days.isEmpty)
                EmptyState(icon: Icons.event_busy_rounded, title: l.monthNoDays, body: '')
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(children: [
                    for (var i = 0; i < view.days.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                      MonthDayTile(
                        key: view.days[i].date == widget.day ? _dayKey : null,
                        day: view.days[i],
                        makesAbsent: view.summary.absenceDates.contains(view.days[i].date),
                        selected: view.days[i].date == widget.day,
                      ),
                    ],
                  ]),
                ),
            ],
          ],
        ),
      ),
        ),
      ]),
    );
  }
}

/// One day of the month: date, in / out, and its late mark (small / big, half duty). [makesAbsent]: this small
/// late completes a group that counts as one absent day.
class MonthDayTile extends ConsumerWidget {
  const MonthDayTile({super.key, required this.day, this.makesAbsent = false, this.selected = false});
  final MonthDay day;
  final bool makesAbsent;

  /// The day a tapped notification opened (FR-M-093).
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final r = day.row;
    final late = day.kind != LateKind.none && r.lateMin > 0;
    final tone = late ? lateTone(context, day.kind) : null;
    final times = [
      if (r.firstIn != null) l.meInToday(f.time(r.firstIn!)),
      if (r.lastOut != null) l.attHubOut(f.time(r.lastOut!)),
    ].join(' · ');
    final override = day.override;
    return Container(
      color: selected ? cs.secondaryContainer : null,
      constraints: const BoxConstraints(minHeight: Sizes.minTarget + Space.s8),
      child: Padding(
        key: Key('month-day-${day.date}'),
        padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: tone?.bg ?? cs.surfaceContainerHigh, borderRadius: Radii.brMd),
            child: Icon(
              day.halfDay ? Icons.timelapse_rounded : (late ? Icons.schedule_rounded : (r.firstIn == null ? Icons.event_busy_rounded : Icons.event_available_rounded)),
              size: 20,
              color: tone?.fg ?? cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: Space.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.date(day.date, withYear: false), style: t.bodyLarge),
              Text(times.isEmpty ? l.attHubStatusNotStarted : times, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
              if (late) ...[
                const SizedBox(height: Space.s4),
                Wrap(spacing: Space.s8, runSpacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  LateBadge(kind: day.kind),
                  Text(lateText(l, f, lateMin: r.lateMin, kind: day.kind), style: t.bodyMedium!.copyWith(color: tone!.fg, fontWeight: FontWeight.w600)),
                ]),
              ],
              if (makesAbsent) ...[
                const SizedBox(height: Space.s4),
                Text(l.lateMakesAbsent, key: const Key('late-makes-absent'), style: t.bodyMedium!.copyWith(color: context.danger, fontWeight: FontWeight.w600)),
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

extension on BuildContext {
  Color get danger => lateTone(this, LateKind.big).fg;
}

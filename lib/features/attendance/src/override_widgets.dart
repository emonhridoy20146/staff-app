import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'attendance_domain.dart';

/// An admin's override of a day on screen (FR-M-093, contract 1.60.0).

/// The override's result in words: "উপস্থিত", "অর্ধেক দিন উপস্থিত", "অনুপস্থিত", …; an unknown status as sent.
String overrideStatusText(AppLocalizations l, DayOverride o) {
  if (o.isHalfDay) return l.attOverrideHalfDay;
  return switch (o.status) {
    'present' => l.attOverridePresent,
    'absent' => l.attOverrideAbsent,
    'leave' => l.attOverrideLeave,
    'holiday' => l.attOverrideHoliday,
    'weekly_off' => l.attOverrideWeeklyOff,
    'late' => l.attOverrideLate,
    _ => o.status,
  };
}

/// "অ্যাডমিন পরিবর্তন করেছেন: উপস্থিত", the reason, and who and when. Words and an icon, not only colour; one
/// TalkBack label for the whole note.
class OverrideNote extends ConsumerWidget {
  const OverrideNote({super.key, required this.change});
  final DayOverride change;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final tone = context.semanticColors.info;
    final o = change;
    // 1.63.0: a correction made in the ERP says so, apart from an admin's change in FOS.
    final head = o.fromErp ? l.attOverrideStatusErp(overrideStatusText(l, o)) : l.attOverrideStatus(overrideStatusText(l, o));
    final reason = o.reason.trim().isEmpty ? null : l.attOverrideReason(o.reason.trim());
    final by = [if (o.byName != null && o.byName!.isNotEmpty) o.byName!, if (o.at != null) f.dateTime(o.at!)];
    final byLine = by.isEmpty ? null : (by.length == 2 ? l.attOverrideBy(by[0], by[1]) : by.single);
    return Semantics(
      container: true,
      label: [head, ?reason, ?byLine].join('. '),
      excludeSemantics: true,
      child: Container(
        key: const Key('att-override'),
        width: double.infinity,
        padding: const EdgeInsets.all(Space.s8),
        decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brSm, border: Border.all(color: tone.fg)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.admin_panel_settings_rounded, size: 18, color: tone.fg),
          const SizedBox(width: Space.s8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(head, style: t.labelLarge!.copyWith(color: tone.fg, fontWeight: FontWeight.w700)),
              if (reason != null) Text(reason, style: t.bodyMedium!.copyWith(color: tone.fg)),
              if (byLine != null) Text(byLine, style: t.bodySmall!.copyWith(color: tone.fg)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// "Your attendance on 12 Nov was marked "present" by Office Admin: reason" — the day a tapped "attendance changed"
/// notification opened, at the top of My month (owner request 2026-12-03).
class OverrideSentence extends ConsumerWidget {
  const OverrideSentence({super.key, required this.date, required this.change});
  final String date;
  final DayOverride change;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final tone = context.semanticColors.info;
    final admin = change.byName?.trim().isNotEmpty ?? false ? change.byName!.trim() : l.attOverrideAnAdmin;
    final text = l.attOverrideSentence(f.date(date), overrideStatusText(l, change), admin, change.reason.trim());
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const Key('att-override-sentence'),
        width: double.infinity,
        padding: const EdgeInsets.all(Space.s12),
        decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brMd, border: Border.all(color: tone.fg)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.admin_panel_settings_rounded, color: tone.fg),
          const SizedBox(width: Space.s8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: tone.fg))),
        ]),
      ),
    );
  }
}

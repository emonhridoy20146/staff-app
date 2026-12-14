import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart' show PromiseRow;
import '../../core/db/colleague_activity.dart';
import '../../core/feature/feature_manifest.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/providers.dart' show databaseProvider;
import '../../core/settings/ui_prefs.dart';
import '../../core/theme/tag_colors.dart' show ActionTone;
import '../auth/auth.dart' show sessionProvider;
import '../customers/customers.dart' show brokenPromiseCountProvider;
import '../../l10n/app_localizations.dart';
import 'src/promise_history.dart';
import 'src/promises.dart';
import 'src/promises_screen.dart';
import 'src/work_log.dart';

/// Promises to pay with a local 09:00 reminder (FR-PRM-001…004, ADR-M06).
final promisesManifest = FeatureManifest(
  name: 'promises',
  flag: 'module.promises',
  permissions: const [Perm.promiseCreate, Perm.promiseView],
  routes: [
    // FR-M-086: the Promise screen (broken · today · upcoming · all) and one customer's full promise history.
    GoRoute(path: '/promises', builder: (_, _) => const PromisesScreen()),
    // Owner request 2026-12-09: "নতুন প্রতিশ্রুতি" on the Promise screen picks the customer first.
    GoRoute(path: '/promises/new', builder: (_, _) => const PromiseCustomerPicker()),
    GoRoute(path: '/promises/history/:customerId', builder: (_, s) => PromiseHistoryScreen(customerId: s.pathParameters['customerId']!)),
  ],
  pullHandlers: [PromisePullHandler()],
  pushHandlers: [PromisePushHandler()],
  customerActions: [
    CustomerActionDef(
      id: 'promise',
      order: 20,
      permission: Perm.promiseCreate,
      icon: Icons.handshake_rounded,
      label: (c) => AppLocalizations.of(c).actionPromise,
      onTap: (c, ref, x) => showPromiseSheet(c, x.customerId),
    ),
  ],
  // FR-M-086 (owner request 2026-11-30): placed high, first in the grid; the red badge is the broken list's count.
  quickActions: [
    QuickActionDef(
      id: 'promises',
      order: 5,
      icon: Icons.handshake_rounded,
      tone: ActionTone.amber,
      label: (l) => l.quickPromises,
      route: '/promises',
      permission: Perm.promiseView,
      badge: (ref) => ref.watch(brokenPromiseCountProvider),
    ),
  ],
  // FR-M-086: "Promise history" on the customer page, under the month card.
  customerSections: [
    CustomerSectionDef(id: 'promise-history', order: 10, permission: Perm.promiseView, builder: (_, id) => PromiseHistorySection(customerId: id)),
  ],
  alertSources: [
    AlertSourceDef(
      id: 'promises-today',
      read: (ref) => [
        for (final p in ref.watch(promisesDueTodayProvider).value ?? const <PromiseRow>[])
          AppAlert(id: 'promise/${p.clientId}', kind: AlertKind.promise, icon: Icons.handshake_rounded, title: (l, f) => l.alertPromiseToday(f.money(p.promisedAmountPoisha)), customerId: p.customerId),
      ],
    ),
  ],
  // FR-M-072's broken list left Home (owner request 2026-12-09): the Promise screen's ভাঙা tab has it, with the
  // follow-up action; Home keeps the counts (the grid badge and the broken-promise count).
  workLogSources: const [WorkLogSourceDef(id: 'promises', watch: watchPromiseWorkLog, handledCustomers: watchPromiseHandledCustomers)],
  timelineSources: [
    TimelineSourceDef(
      id: 'promises',
      watch: (context, ref, id) {
        final l = AppLocalizations.of(context);
        final lang = Localizations.localeOf(context).languageCode;
        return combineLatest2(watchPromisesFor(ref, id), watchColleagueActivities(ref.read(databaseProvider), id, 'promise'), (rows, others) {
          final f = ref.read(fmtProvider);
          final myName = ref.read(sessionProvider).user?.name.of(lang);
          // FR-M-072: a chain shows its attempt number on every promise in it (attempt 1 too, once followed up).
          final inChain = {for (final p in rows) if (p.followUpOf != null) p.followUpOf!};
          return [
            for (final p in rows)
              TimelineEntry(
                at: p.createdAt,
                icon: p.attempt > 1 ? Icons.replay_rounded : Icons.handshake_rounded,
                title: l.timelinePromise(f.money(p.promisedAmountPoisha), f.date(p.promisedDate)),
                subtitle: [
                  if (p.attempt > 1 || inChain.contains(p.serverId) || inChain.contains(p.clientId)) l.promiseAttempt(f.num(p.attempt)),
                  f.dateTime(p.createdAt),
                  if ((p.createdByName ?? myName) != null) l.timelinePromiseBy((p.createdByName ?? myName)!),
                  if (p.note != null) p.note!,
                ].join(' · '),
                statusChip: Builder(builder: (c) => promiseStatusChip(c, p)),
                trailing: needsFollowUp(p, rows) && ref.read(accessProvider).can(Perm.promiseCreate) ? PromiseFollowUpButton(promise: p) : null,
              ),
            for (final o in others)
              TimelineEntry(
                at: o.at,
                icon: Icons.handshake_rounded,
                title: l.timelinePromise(f.money(o.amountPoisha ?? 0), o.promisedDate == null ? '' : f.date(o.promisedDate!)),
                subtitle: [f.dateTime(o.at), l.timelinePromiseBy(o.staffName), if (o.note != null) o.note!].join(' · '),
              ),
          ];
        });
      },
    ),
  ],
);

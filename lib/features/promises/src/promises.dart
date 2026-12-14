import 'dart:async';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/colleague_activity.dart';
import '../../../core/format/money.dart';
import '../../../core/location/action_location.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/notifications/reminders.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/sync/sync_handlers.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../core/ui/busy.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/fix_quality_view.dart';
import '../../../core/ui/status_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../../customers/customers.dart';

/// Who made a promise, as the lists show it (owner request 2026-12-03): "আমি" for my own, else "Name · branch code".
/// [mine] is a promise this phone made; [makerId] the server's `createdBy`. The branch code is [branchCode] (the
/// customer's branch: a field staff member has no staff directory); it is not added twice. Null when nobody is known.
String? promiseMakerLabel(AppLocalizations l, {bool mine = false, String? makerId, String? makerName, String? myId, String? branchCode}) {
  if (mine || (makerId != null && makerId == myId)) return l.promiseByMe;
  final name = makerName?.trim();
  if (name == null || name.isEmpty) return null;
  final code = branchCode?.trim();
  if (code == null || code.isEmpty || name.endsWith(' · $code')) return name;
  return '$name · $code';
}

/// "promised by" for a customer's latest promise (contract 1.64.0: `latest.maker`, never the older open promise),
/// falling back to `createdBy` / `createdByName` from an older server.
String? latestMakerLabel(AppLocalizations l, PromiseCycleLatest? latest, {String? myId, String? customerBranchCode}) => latest == null
    ? null
    : promiseMakerLabel(
        l,
        makerId: latest.maker?.id ?? latest.createdBy,
        makerName: (latest.maker?.name.isNotEmpty ?? false) ? latest.maker!.name : latest.createdByName,
        myId: myId,
        branchCode: latest.maker?.branchCode ?? customerBranchCode,
      );

/// The promise's owner (the customer's assignee then) when someone else made it: "Rakib · BRL01" (1.64.0).
String? latestOwnerLabel(PromiseCycleLatest? latest) {
  final o = latest?.owner, m = latest?.maker;
  if (o == null || o.name.isEmpty || (m != null && o.id == m.id)) return null;
  return o.branchCode == null ? o.name : '${o.name} · ${o.branchCode}';
}

/// Max days ahead a promise may be set (spec default, FR-PRM-001).
const promiseMaxDaysAhead = 30;

/// Stable 31-bit notification id for a promise clientId.
int reminderIdFor(String clientId) => clientId.hashCode & 0x7fffffff;

class PromisePullHandler implements PullHandler {
  @override
  String get entity => 'promise';
  @override
  Future<void> upsert(AppDatabase db, String id, Json d) async {
    final clientId = (d['clientId'] as String?) ?? id;
    // A colleague's promise (FR-M-057): kept apart so "my promises" and the reminders stay mine.
    // `ownerId` is the customer's assignee; who made the promise is `createdBy` (contract 1.31.0).
    final owner = d['ownerId'] as String?;
    final maker = (d['createdBy'] as String?) ?? owner;
    final me = await savedUserId(db);
    if (isColleague(me: me, staffId: maker) && isColleague(me: me, staffId: owner)) {
      await upsertColleagueActivity(
        db,
        kind: 'promise',
        serverId: id,
        customerId: d['customerId'] as String,
        staffId: maker!,
        staffName: (d['createdByName'] as String?) ?? (d['ownerName'] as String?) ?? '',
        at: d['createdAt'] == null ? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true) : DateTime.parse(d['createdAt'] as String).toUtc(),
        amountPoisha: (d['promisedAmountPoisha'] as num?)?.toInt(),
        promisedDate: d['promisedDate'] as String?,
        status: (d['status'] as String?) ?? 'open',
        note: d['note'] as String?,
      );
      return;
    }
    await db.into(db.promises).insertOnConflictUpdate(PromisesCompanion.insert(
          clientId: clientId,
          serverId: Value(id),
          customerId: d['customerId'] as String,
          erpPlanId: Value(d['erpPlanId'] as String?),
          promisedDate: d['promisedDate'] as String,
          promisedAmountPoisha: (d['promisedAmountPoisha'] as num).toInt(),
          paidTowardsPoisha: Value(((d['paidTowardsPoisha'] as num?) ?? 0).toInt()),
          status: Value((d['status'] as String?) ?? 'open'),
          note: Value(d['note'] as String?),
          createdByName: Value(isColleague(me: me, staffId: maker) ? d['createdByName'] as String? : null),
          followUpOf: Value(d['followUpOf'] as String?),
          followUpId: Value(d['followUpId'] as String?),
          attempt: Value(((d['attempt'] as num?) ?? 1).toInt()),
          createdAt: d['createdAt'] == null ? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true) : DateTime.parse(d['createdAt'] as String).toUtc(),
          syncState: const Value('synced'),
        ));
  }

  @override
  Future<void> delete(AppDatabase db, String id, {String? reason}) async {
    await (db.delete(db.promises)..where((t) => t.serverId.equals(id))).go();
    await deleteColleagueActivity(db, 'promise', id);
  }
}

/// FR-M-125: the server refused a promise saved on this phone, so what the save did here is undone. The promise
/// itself stays, marked `rejected` (never deleted; its reason is under Problems). It used to stay `open`: on
/// Home and in "promised today", with the customer's earlier promise shown as superseded although the server
/// still had that one open. Now the newest promise this save superseded is open again (when no other promise of
/// the customer is open), and the customer's open-promise fields follow; with none, they are cleared.
Future<void> undoRefusedPromise(AppDatabase db, String clientId) async {
  final p = await (db.select(db.promises)..where((t) => t.clientId.equals(clientId))).getSingleOrNull();
  if (p == null) return;
  final stillOpen = await (db.select(db.promises)..where((t) => t.customerId.equals(p.customerId) & t.status.equals('open'))).get();
  PromiseRow? back;
  if (stillOpen.isEmpty) {
    back = await (db.select(db.promises)
          ..where((t) => t.customerId.equals(p.customerId) & t.status.equals('superseded') & t.clientId.isNotValue(p.clientId) & t.createdAt.isSmallerOrEqualValue(p.createdAt))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(1))
        .getSingleOrNull();
    if (back != null) {
      // Its reminder was cancelled when it was superseded; [cancelRefusedPromiseReminders] sets it again.
      await (db.update(db.promises)..where((t) => t.clientId.equals(back!.clientId)))
          .write(const PromisesCompanion(status: Value('open'), reminderScheduled: Value(false)));
    }
  }
  final open = back ?? (stillOpen.isEmpty ? null : stillOpen.first);
  await (db.update(db.customers)..where((t) => t.serverId.equals(p.customerId) & (t.openPromiseId.equals(p.clientId) | t.openPromiseId.isNull()))).write(
    CustomersCompanion(
      openPromiseId: Value(open == null ? null : (open.serverId ?? open.clientId)),
      openPromiseDate: Value(open?.promisedDate),
      openPromisePoisha: Value(open?.promisedAmountPoisha),
    ),
  );
}

/// FR-M-125: the local reminders of promises the server refused are cancelled (a push handler cannot reach the
/// scheduler, so the app calls this after each sync). Cancelling twice is harmless.
/// FR-M-127: the earlier promise a refusal opened again lost its reminder when it was superseded, so with
/// [reminderText] (the app's language) its reminder is set again, once. Only my own promises (not a colleague's)
/// of a customer with a refused promise; a date already past is skipped by the scheduler.
Future<int> cancelRefusedPromiseReminders(
  AppDatabase db,
  ReminderScheduler reminders, {
  ({String title, String body}) Function(PromiseRow p, CustomerRow? c)? reminderText,
}) async {
  final refused = await (db.select(db.promises)..where((t) => t.status.equals('rejected'))).get();
  for (final p in refused) {
    try {
      await reminders.cancel(reminderIdFor(p.clientId));
    } catch (_) {}
  }
  if (reminderText != null && refused.isNotEmpty) {
    final customers = {for (final p in refused) p.customerId};
    final reopened = await (db.select(db.promises)
          ..where((t) => t.customerId.isIn(customers) & t.status.equals('open') & t.reminderScheduled.equals(false) & t.createdByName.isNull()))
        .get();
    for (final p in reopened) {
      final c = await (db.select(db.customers)..where((t) => t.serverId.equals(p.customerId))).getSingleOrNull();
      final text = reminderText(p, c);
      try {
        await reminders.schedulePromise(id: reminderIdFor(p.clientId), businessDate: p.promisedDate, title: text.title, body: text.body);
        await (db.update(db.promises)..where((t) => t.clientId.equals(p.clientId))).write(const PromisesCompanion(reminderScheduled: Value(true)));
      } catch (_) {
        // Best effort, as when saving (notification permission may be denied).
      }
    }
  }
  return refused.length;
}

class PromisePushHandler implements PushResultHandler {
  @override
  Set<String> get mutationTypes => const {'promise', 'promise_cancel'};
  @override
  Future<void> onResult(AppDatabase db, OutboxRow m, SyncPushResult r) async {
    if (m.entity != 'promise') return;
    final refused = r.result == 'rejected' && !r.retryable;
    await (db.update(db.promises)..where((t) => t.clientId.equals(m.mutationId))).write(
      PromisesCompanion(serverId: Value(r.entityId), syncState: Value(r.result == 'rejected' ? 'failed' : 'synced'), status: refused ? const Value('rejected') : const Value.absent()),
    );
    if (refused) await undoRefusedPromise(db, m.mutationId);
  }
}

Stream<List<PromiseRow>> watchPromisesFor(WidgetRef ref, String customerId) {
  final db = ref.read(databaseProvider);
  return (db.select(db.promises)..where((t) => t.customerId.equals(customerId))..orderBy([(t) => OrderingTerm.desc(t.createdAt)])..limit(10)).watch();
}

/// Open promises that fall due today (FR-M-044): the bell lists them.
final promisesDueTodayProvider = StreamProvider<List<PromiseRow>>((ref) {
  final db = ref.watch(databaseProvider);
  final today = ref.watch(businessDateProvider);
  return (db.select(db.promises)..where((t) => t.status.equals('open') & t.promisedDate.equals(today))).watch();
});

/// Promises created today by me (end-of-day summary).
final todayPromiseCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final start = parseBusinessDate(ref.watch(businessDateProvider)).subtract(dhakaOffset);
  final q = db.selectOnly(db.promises)
    ..addColumns([db.promises.clientId.count()])
    ..where(db.promises.createdAt.isBiggerOrEqualValue(start) & db.promises.createdByName.isNull());
  return q.map((r) => r.read(db.promises.clientId.count()) ?? 0).watchSingle();
});

/// The id a follow-up names: the server id once the promise is on the server, else its clientId.
String promiseRefId(PromiseRow p) => p.serverId ?? p.clientId;

/// A broken promise nobody has followed up yet (FR-M-072): the server names no follow-up (`followUpId`, which
/// also covers a colleague's) and no promise on this phone names it in `followUpOf` (one not sent yet).
bool needsFollowUp(PromiseRow p, Iterable<PromiseRow> all) =>
    p.status == 'broken' && p.followUpId == null && !all.any((q) => q.followUpOf != null && (q.followUpOf == p.serverId || q.followUpOf == p.clientId));

/// The customer's latest broken promise without a follow-up, if any: a new promise on this customer follows it up.
Future<PromiseRow?> brokenToFollowUp(AppDatabase db, String customerId) async {
  final all = await (db.select(db.promises)..where((t) => t.customerId.equals(customerId))..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
  for (final p in all) {
    if (needsFollowUp(p, all)) return p;
  }
  return null;
}

/// Broken promises without a follow-up, oldest due first (Today card, FR-M-072).
Stream<List<PromiseRow>> watchBrokenWithoutFollowUp(AppDatabase db) =>
    (db.select(db.promises)..orderBy([(t) => OrderingTerm.asc(t.promisedDate)])).watch().map((all) => [for (final p in all) if (needsFollowUp(p, all)) p]);

final brokenWithoutFollowUpProvider = StreamProvider<List<PromiseRow>>((ref) => watchBrokenWithoutFollowUp(ref.watch(databaseProvider)));

/// Records a promise offline-first (FR-PRM-001). A new promise supersedes
/// the open one locally; the server does the same on push.
///
/// Follow-up (contract 1.45.0, FR-M-072): when the customer has a broken promise without a follow-up, the new
/// promise is its follow-up: it carries `followUpOf` (the broken promise's id) and the next `attempt` number.
/// [followUpOf] names the broken promise explicitly (the "New promise (follow-up)" action).
Future<void> recordPromise(
  WidgetRef ref, {
  PromiseRow? followUpOf,
  required String customerId,
  required String date,
  required int amountPoisha,
  String? note,
  String? erpPlanId,
  required String reminderTitle,
  required String reminderBody,
  GeoFix? fix,
  String? noFixReason,
}) =>
    ref.read(promiseServiceProvider).record(
          followUpOf: followUpOf,
          customerId: customerId,
          date: date,
          amountPoisha: amountPoisha,
          note: note,
          erpPlanId: erpPlanId,
          reminderTitle: reminderTitle,
          reminderBody: reminderBody,
          fix: fix,
          noFixReason: noFixReason,
        );

/// Saving a promise from anywhere (screens use [recordPromise]; tests use this).
class PromiseService {
  PromiseService(this._ref);
  final Ref _ref;
  Future<void> record({
    PromiseRow? followUpOf,
    required String customerId,
    required String date,
    required int amountPoisha,
    String? note,
    String? erpPlanId,
    required String reminderTitle,
    required String reminderBody,
    GeoFix? fix,
    String? noFixReason,
  }) =>
      _record(_ref,
          followUpOf: followUpOf,
          customerId: customerId,
          date: date,
          amountPoisha: amountPoisha,
          note: note,
          erpPlanId: erpPlanId,
          reminderTitle: reminderTitle,
          reminderBody: reminderBody,
          fix: fix,
          noFixReason: noFixReason);
}

final promiseServiceProvider = Provider<PromiseService>(PromiseService.new);

Future<void> _record(
  Ref ref, {
  PromiseRow? followUpOf,
  required String customerId,
  required String date,
  required int amountPoisha,
  String? note,
  String? erpPlanId,
  required String reminderTitle,
  required String reminderBody,
  GeoFix? fix,
  String? noFixReason,
}) async {
  final db = ref.read(databaseProvider);
  final id = const Uuid().v7();
  final at = ref.read(clockProvider).nowUtc();
  final repo = ref.read(customerRepositoryProvider);
  final open = await (db.select(db.promises)..where((t) => t.customerId.equals(customerId) & t.status.equals('open'))).get();
  final prev = followUpOf ?? await brokenToFollowUp(db, customerId);
  final attempt = prev == null ? 1 : prev.attempt + 1;
  await db.transaction(() async {
    for (final p in open) {
      await (db.update(db.promises)..where((t) => t.clientId.equals(p.clientId))).write(const PromisesCompanion(status: Value('superseded')));
    }
    await db.into(db.promises).insert(PromisesCompanion.insert(
          clientId: id,
          customerId: customerId,
          erpPlanId: Value(erpPlanId),
          promisedDate: date,
          promisedAmountPoisha: amountPoisha,
          note: Value(note),
          createdAt: at,
          followUpOf: Value(prev == null ? null : promiseRefId(prev)),
          attempt: Value(attempt),
        ));
    await repo.applyLocalPromise(customerId, id: id, date: date, amountPoisha: amountPoisha, createdDate: businessDateOf(at));
    await ref.read(outboxWriterProvider).enqueue(mutationId: id, entity: 'promise', payload: {
      'clientId': id,
      'customerId': customerId,
      'erpPlanId': ?erpPlanId,
      'promisedDate': date,
      'promisedAmountPoisha': amountPoisha,
      'note': ?note,
      if (prev != null) 'followUpOf': promiseRefId(prev),
      // Contract 1.58.0 (FR-LOC-018, FR-M-090): where the promise was made; null + the reason without a fix.
      ...geoFields(fix, noFixReason),
    }, dependsOn: prev != null && prev.serverId == null ? [prev.clientId] : const []);
  });
  final reminders = ref.read(reminderSchedulerProvider);
  for (final p in open) {
    unawaited(reminders.cancel(reminderIdFor(p.clientId)).catchError((Object _) {}));
  }
  try {
    await reminders.schedulePromise(id: reminderIdFor(id), businessDate: date, title: reminderTitle, body: reminderBody);
    await (db.update(db.promises)..where((t) => t.clientId.equals(id))).write(const PromisesCompanion(reminderScheduled: Value(true)));
  } catch (_) {
    // Reminder is best effort (notification permission may be denied).
  }
  unawaited(ref.read(syncEngineProvider).kick(reason: 'promise'));
}

/// Cancels an open promise. Depends on the create if it is not yet pushed.
Future<void> cancelPromise(WidgetRef ref, PromiseRow p) async {
  final db = ref.read(databaseProvider);
  final id = const Uuid().v7();
  await db.transaction(() async {
    await (db.update(db.promises)..where((t) => t.clientId.equals(p.clientId))).write(const PromisesCompanion(status: Value('cancelled')));
    await ref.read(customerRepositoryProvider).applyLocalPromise(p.customerId, id: null, date: null, amountPoisha: null);
    await ref.read(outboxWriterProvider).enqueue(
      mutationId: id,
      entity: 'promise_cancel',
      payload: {'clientId': id, 'promiseId': p.serverId ?? p.clientId},
      dependsOn: p.serverId == null ? [p.clientId] : const [],
    );
  });
  unawaited(ref.read(reminderSchedulerProvider).cancel(reminderIdFor(p.clientId)).catchError((Object _) {}));
  unawaited(ref.read(syncEngineProvider).kick(reason: 'promise'));
}

String promiseStatusLabel(AppLocalizations l, String s) => switch (s) {
      'kept' => l.promiseStatusKept,
      'partially_kept' => l.promiseStatusPartial,
      'broken' => l.promiseStatusBroken,
      'cancelled' => l.promiseStatusCancelled,
      'superseded' => l.promiseStatusSuperseded,
      'rejected' => l.promiseStatusRejected,
      _ => l.promiseStatusOpen,
    };

AppStatus promiseStatusTone(String s) => switch (s) {
      'kept' => AppStatus.paid,
      'partially_kept' => AppStatus.current,
      'broken' => AppStatus.overdue,
      'open' => AppStatus.promised,
      'rejected' => AppStatus.overdue,
      _ => AppStatus.pending,
    };

Future<void> showPromiseSheet(BuildContext context, String customerId, {PromiseRow? followUpOf}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PromiseSheet(customerId: customerId, followUpOf: followUpOf),
    );

class _PromiseSheet extends ConsumerStatefulWidget {
  const _PromiseSheet({required this.customerId, this.followUpOf});
  final String customerId;
  final PromiseRow? followUpOf;
  @override
  ConsumerState<_PromiseSheet> createState() => _PromiseSheetState();
}

class _PromiseSheetState extends ConsumerState<_PromiseSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late String _today;
  String? _date;
  bool _busy = false;
  bool _prefilled = false;
  PromiseRow? _broken;
  // FR-M-090: looked for while the sheet is filled in, so saving does not wait.
  late Future<GeoFix?> _fix = ref.read(locationEngineProvider).currentFix(timeout: const Duration(seconds: 15));

  @override
  void initState() {
    super.initState();
    _today = ref.read(clockProvider).businessDate();
    _date = _plus(1);
    _broken = widget.followUpOf;
    if (_broken == null) {
      unawaited(brokenToFollowUp(ref.read(databaseProvider), widget.customerId).then((p) {
        if (mounted && p != null) setState(() => _broken = p);
      }));
    }
  }

  String _plus(int days) => businessDateOf(parseBusinessDate(_today).subtract(dhakaOffset).add(Duration(days: days, hours: 12)));

  Future<void> _pick() async {
    final base = parseBusinessDate(_today);
    final picked = await showDatePicker(
      context: context,
      initialDate: parseBusinessDate(_date ?? _today),
      firstDate: base,
      lastDate: base.add(const Duration(days: promiseMaxDaysAhead)),
    );
    if (picked != null) {
      setState(() => _date = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final customer = ref.watch(customerProvider(widget.customerId)).value;
    if (customer != null && !_prefilled) {
      _prefilled = true;
      final suggested = customer.row.installmentPoisha ?? (customer.row.overduePoisha > 0 ? customer.row.overduePoisha : customer.outstanding);
      if (suggested > 0) _amount.text = '${suggested ~/ 100}';
    }
    final poisha = parseMoneyInput(_amount.text) ?? 0;
    final quick = [(l.promiseToday, _plus(0)), (l.promiseTomorrow, _plus(1)), (l.promiseIn3, _plus(3)), (l.promiseIn7, _plus(7))];
    final isQuick = quick.any((q) => q.$2 == _date);
    final hasOpen = customer?.row.openPromiseDate != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(Space.s24, 0, Space.s24, MediaQuery.of(context).viewInsets.bottom + Space.s24),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_broken == null ? l.promiseTitle : l.promiseFollowUpAction, style: t.titleLarge),
          if (customer != null) Text(customer.nameOf(Localizations.localeOf(context).languageCode), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          if (_broken != null) ...[
            const SizedBox(height: Space.s12),
            InfoBanner(
              icon: Icons.replay_rounded,
              tone: BannerTone.warning,
              text: '${l.promiseFollowUpOf(f.money(_broken!.promisedAmountPoisha), f.date(_broken!.promisedDate))} · ${l.promiseAttempt(f.num(_broken!.attempt + 1))}',
            ),
          ],
          const SizedBox(height: Space.s16),
          Text(l.promiseDate, style: t.titleSmall),
          const SizedBox(height: Space.s8),
          Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
            for (final q in quick)
              ChoiceChip(
                showCheckmark: false,
                selected: _date == q.$2,
                label: Text('${q.$1} · ${f.date(q.$2)}'),
                onSelected: (_) => setState(() => _date = q.$2),
              ),
            ChoiceChip(
              showCheckmark: false,
              avatar: const Icon(Icons.calendar_month_rounded, size: 18),
              selected: !isQuick && _date != null,
              label: Text(!isQuick && _date != null ? f.date(_date!) : l.promisePickDate),
              onSelected: (_) => _pick(),
            ),
          ]),
          const SizedBox(height: Space.s16),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            style: t.headlineSmall,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(prefixText: '৳ ', labelText: l.promiseAmount, helperText: poisha > 0 ? f.words(poisha) : null),
          ),
          const SizedBox(height: Space.s12),
          TextField(controller: _note, maxLength: 500, decoration: InputDecoration(labelText: l.promiseNote)),
          if (hasOpen) ...[
            const SizedBox(height: Space.s4),
            InfoBanner(
              icon: Icons.swap_horiz_rounded,
              tone: BannerTone.warning,
              text: l.promiseReplaces(f.money(customer!.row.openPromisePoisha ?? 0), f.date(customer.row.openPromiseDate!)),
            ),
          ],
          // FR-M-143: the fix being taken for the promise, graded with its ±m; it never holds the promise back.
          const SizedBox(height: Space.s12),
          FixQualityLine(key: const Key('promise-fix'), fix: _fix),
          const SizedBox(height: Space.s12),
          Row(children: [
            Icon(Icons.notifications_active_rounded, size: 18, color: cs.onSurfaceVariant),
            const SizedBox(width: Space.s8),
            Expanded(child: Text(l.promiseReminder, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant))),
          ]),
          const SizedBox(height: Space.s16),
          FilledButton(
            onPressed: poisha <= 0 || _date == null || _busy || customer == null
                ? null
                : () async {
                    setState(() => _busy = true);
                    final fix = await _fix;
                    final noFixReason = fix == null ? ref.read(locationEngineProvider).lastFailureReason : null;
                    if (!context.mounted) return;
                    // FR-M-090: tracking.requireLocationForActions — no promise without a location.
                    if (!await allowActionWithFix(context, ref, fix, reason: noFixReason)) {
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _fix = ref.read(locationEngineProvider).currentFix(timeout: const Duration(seconds: 15));
                        });
                      }
                      return;
                    }
                    if (!context.mounted) return;
                    final name = customer.nameOf(Localizations.localeOf(context).languageCode);
                    final note = _note.text.trim();
                    await recordPromise(
                      ref,
                      followUpOf: _broken,
                      customerId: widget.customerId,
                      date: _date!,
                      amountPoisha: poisha,
                      note: note.isEmpty ? null : note,
                      reminderTitle: l.reminderTitle(name),
                      reminderBody: l.reminderBody(f.money(poisha)),
                      fix: fix,
                      noFixReason: noFixReason,
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    showAppSnack(context, savedWithFix(l, f, l.promiseSaved, fix));
                  },
            // FR-M-096: a spinner while the promise waits for the location and is saved.
            child: BusyLabel(busy: _busy, label: l.actionSave),
          ),
        ]),
      ),
    );
  }
}

/// Small row used on the customer timeline for a promise.
Widget promiseStatusChip(BuildContext context, PromiseRow p) {
  final l = AppLocalizations.of(context);
  return StatusBadge(promiseStatusTone(p.status), dense: true, label: p.syncState == 'queued' && p.status == 'open' ? l.statusQueued : promiseStatusLabel(l, p.status));
}

/// "New promise (follow-up)" on a broken promise that has none yet (FR-M-072); 48 dp. With [promise] the new
/// promise follows that one; with only [customerId] (a customer in the broken list, FR-M-086) the sheet finds the
/// customer's broken promise to follow up itself.
class PromiseFollowUpButton extends StatelessWidget {
  const PromiseFollowUpButton({super.key, this.promise, this.customerId}) : assert(promise != null || customerId != null);
  final PromiseRow? promise;
  final String? customerId;
  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () => showPromiseSheet(context, promise?.customerId ?? customerId!, followUpOf: promise),
        icon: const Icon(Icons.replay_rounded),
        label: Text(AppLocalizations.of(context).promiseFollowUpAction),
      );
}

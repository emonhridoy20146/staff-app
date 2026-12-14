import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/location/geofence.dart';
import '../../../core/ui/far_confirm.dart';
import '../../../core/ui/fix_quality_view.dart';
import '../../../core/api/api_models.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/colleague_activity.dart';
import '../../../core/location/action_location.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/media/media.dart';
import '../../../core/providers.dart';
import '../../../core/sync/outbox.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/sync/sync_handlers.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/busy.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../attendance/attendance.dart';
import '../../cowork/cowork.dart';
import '../../customers/customers.dart';

const visitOutcomes = ['paid', 'partial_paid', 'promised', 'not_home', 'refused', 'shifted_address', 'customer_dead', 'runaway', 'product_returned_request', 'other'];

String outcomeLabel(AppLocalizations l, String o) => switch (o) {
      'paid' => l.visitOutcomePaid,
      'partial_paid' => l.visitOutcomePartial,
      'promised' => l.visitOutcomePromised,
      'not_home' => l.visitOutcomeNotHome,
      'refused' => l.visitOutcomeRefused,
      'shifted_address' => l.visitOutcomeShifted,
      'customer_dead' => l.visitOutcomeDead,
      'runaway' => l.visitOutcomeRunaway,
      'product_returned_request' => l.visitOutcomeReturn,
      'other' => l.visitOutcomeOther,
      // Contract: a value this app does not know yet is shown as its code.
      _ => o,
    };

IconData outcomeIcon(String o) => switch (o) {
      'paid' => Icons.task_alt_rounded,
      'partial_paid' => Icons.timelapse_rounded,
      'promised' => Icons.handshake_rounded,
      'not_home' => Icons.door_front_door_rounded,
      'refused' => Icons.block_rounded,
      'shifted_address' => Icons.moving_rounded,
      'customer_dead' => Icons.sentiment_very_dissatisfied_rounded,
      'runaway' => Icons.directions_run_rounded,
      'product_returned_request' => Icons.assignment_return_rounded,
      _ => Icons.more_horiz_rounded,
    };

class VisitPushHandler implements PushResultHandler {
  @override
  Set<String> get mutationTypes => const {'visit', 'visit_checkout'};
  @override
  Future<void> onResult(AppDatabase db, OutboxRow m, SyncPushResult r) async {
    if (m.entity != 'visit' || m.op != 'create') return;
    await (db.update(db.visits)..where((t) => t.clientId.equals(m.mutationId))).write(
      VisitsCompanion(serverId: Value(r.entityId), syncState: Value(r.result == 'rejected' ? 'failed' : 'synced')),
    );
  }
}

/// Pull: visits by others on my customers (last 5) and server copies of mine.
class VisitPullHandler implements PullHandler {
  @override
  String get entity => 'visit';
  @override
  Future<void> upsert(AppDatabase db, String id, Json d) async {
    final clientId = (d['clientId'] as String?) ?? id;
    final geo = (d['geo'] as Json?) ?? const {};
    // 1.9.0: coWork is null for a single visit, and also when the server
    // could not confirm the claim (flag cowork_invalid) — then it is single.
    final coWork = d['coWork'] as Json?;
    // A colleague's visit (FR-M-057): kept apart so my own counts stay mine; a joint visit I took part in is mine too.
    final me = await savedUserId(db);
    final staffId = d['userId'] as String?;
    final partners = ((coWork?['participantIds'] as List?) ?? const []).cast<String>();
    if (isColleague(me: me, staffId: staffId) && !partners.contains(me)) {
      await upsertColleagueActivity(
        db,
        kind: 'visit',
        serverId: id,
        customerId: d['customerId'] as String,
        staffId: staffId!,
        staffName: (d['userName'] as String?) ?? '',
        at: DateTime.parse(d['checkInAt'] as String).toUtc(),
        outcome: (d['outcome'] as String?) ?? 'other',
      );
      return;
    }
    await db.into(db.visits).insertOnConflictUpdate(VisitsCompanion.insert(
          clientId: clientId,
          serverId: Value(id),
          customerId: d['customerId'] as String,
          checkInAt: DateTime.parse(d['checkInAt'] as String).toUtc(),
          outcome: (d['outcome'] as String?) ?? 'other',
          lat: Value((geo['lat'] as num?)?.toDouble()),
          lng: Value((geo['lng'] as num?)?.toDouble()),
          distanceToPinM: Value((d['distanceToPinM'] as num?)?.toInt()),
          // FR-M-143 (contract 1.96.0): the server's accuracy-aware answer; an unknown value is kept as absent.
          pinCheck: Value(PinCheck.fromWire(d['pinCheck'])?.wire),
          syncState: const Value('synced'),
          userId: Value(d['userId'] as String?),
          coWorkSessionId: Value(coWork?['sessionId'] as String?),
          coWorkParticipantIdsJson: Value(coWork == null ? null : jsonEncode(coWork['participantIds'] ?? const [])),
        ));
  }

  @override
  Future<void> delete(AppDatabase db, String id, {String? reason}) => deleteColleagueActivity(db, 'visit', id);
}

/// Media hook: once a visit's photos are on the server, they are linked to the visit with a `visit_photo`
/// mutation (contract 1.83.0, FR-M-112): `{visitClientId, photoMediaIds}`, sent after the visit itself.
///
/// Until 0.13.0 the link was a second `visit` mutation (`op: update`, `{clientId, photoMediaIds}`) that field-api
/// read as a new visit and refused, so it stood in Problems as a refused "Visit" (owner report 2026-12-12). Since
/// 1.83.0 the server takes that old shape as a photo link too; see [resendOldVisitPhotoLinks].
/// Called again for the same visit and photos it queues nothing.
Future<void> linkVisitPhotos(OutboxWriter outbox, AppDatabase db, String visitClientId, List<String> mediaIds) async {
  if (mediaIds.isEmpty) return;
  await db.transaction(() async {
    await (db.update(db.visits)..where((t) => t.clientId.equals(visitClientId))).write(VisitsCompanion(photoMediaClientIdsJson: Value(jsonEncode(mediaIds))));
    await _queueVisitPhotoLink(outbox, db, visitClientId, mediaIds);
  });
}

/// Queues the link unless one for these photos is already there (waiting, sent or refused; a link the user
/// deleted by hand does not count, so the photos are linked after all). The mutation id is made once, here.
Future<bool> _queueVisitPhotoLink(OutboxWriter outbox, AppDatabase db, String visitClientId, List<String> mediaIds) async {
  final links = await (db.select(db.outbox)
        ..where((t) =>
            t.state.isNotValue('discarded') &
            ((t.entity.equals('visit_photo') & t.payloadJson.like('%"visitClientId":"$visitClientId"%')) |
                (t.entity.equals('visit') & t.op.equals('update') & t.payloadJson.like('%"clientId":"$visitClientId"%')))))
      .get();
  for (final l in links) {
    final sent = ((jsonDecode(l.payloadJson) as Map)['photoMediaIds'] as List?)?.cast<String>() ?? const <String>[];
    if (mediaIds.every(sent.contains)) return false;
  }
  await outbox.enqueue(
    mutationId: const Uuid().v7(),
    entity: 'visit_photo',
    dependsOn: [visitClientId],
    payload: {'visitClientId': visitClientId, 'photoMediaIds': mediaIds},
  );
  return true;
}

/// App open (FR-M-112): photo links that never reached the server go now.
/// * A link an older build sent as a `visit` update and the server refused is put back in the queue once, with
///   the same mutation id: field-api 1.83.0 accepts that shape. Refused again (an older server), it stays in
///   Problems as before, never deleted.
/// * A visit whose photos are on the server but has no link at all (saved while the app sent none) gets one.
/// Returns how many links were queued or put back.
Future<int> resendVisitPhotoLinks(OutboxWriter outbox, AppDatabase db) async {
  var n = 0;
  if (await db.kvGet(_oldLinksResentKey) == null) {
    n += await (db.update(db.outbox)..where((t) => t.entity.equals('visit') & t.op.equals('update') & t.state.equals('failed')))
        .write(const OutboxCompanion(state: Value('pending'), nextAttemptAt: Value(null)));
    await db.kvSet(_oldLinksResentKey, 'true');
  }
  final withPhotos = await (db.select(db.visits)..where((t) => t.photoMediaClientIdsJson.isNotValue('[]') & t.userName.isNull())).get();
  for (final v in withPhotos) {
    final ids = (jsonDecode(v.photoMediaClientIdsJson) as List).cast<String>();
    if (ids.isEmpty) continue;
    if (await db.transaction(() => _queueVisitPhotoLink(outbox, db, v.clientId, ids))) n++;
  }
  return n;
}

const _oldLinksResentKey = 'visits.oldPhotoLinksResent';

/// A visit's photo link in the outbox (the new `visit_photo`, or an older build's `visit` update): never a visit
/// of its own.
bool isVisitPhotoLink(String entity, String op) => entity == 'visit_photo' || (entity == 'visit' && op == 'update');

/// What saving a visit did: the visit is always saved; [photoSaved] is false when its photo could not be kept.
typedef VisitSaved = ({String id, bool photoSaved});

/// FR-M-108 (field-api FR-VIS-007, CLAUDE.md §2.6): whether a visit may take a GPS fix now. Someone who does
/// attendance takes one only on duty — on a break only when the office lets tracking run during breaks
/// (`location.trackDuringBreak`), as for tracking points. Someone without attendance (super admin, attendance off)
/// has no duty hours, so always. [dayStatus] is `DayStatus.name` of today, null before the day is known.
bool visitMayTakeFix({required bool attendanceApplies, required String? dayStatus, required bool trackDuringBreak}) {
  if (!attendanceApplies) return true;
  return dayStatus == 'onDuty' || (dayStatus == 'onBreak' && trackDuringBreak);
}

/// Saves a visit offline. [cowork] = the session it was made in (joint
/// visit, FR-CW-003); the server works out who took part.
Future<VisitSaved> recordVisit(WidgetRef ref, {required Customer customer, required String outcome, required GeoFix? fix, String? geoReason, Uint8List? photo, String? note, CoworkSession? cowork}) =>
    ref.read(visitServiceProvider).record(customer: customer, outcome: outcome, fix: fix, geoReason: geoReason, photo: photo, note: note, cowork: cowork);

class VisitService {
  VisitService(this._ref);
  final Ref _ref;

  /// [geoReason] says why [fix] is null when the caller knows better than the engine (`off_duty`, FR-M-108).
  /// The visit and its note are one local save; the photo comes after and can never undo or hold them (FR-M-112).
  Future<VisitSaved> record({required Customer customer, required String outcome, required GeoFix? fix, String? geoReason, Uint8List? photo, String? note, CoworkSession? cowork}) async {
    final ref = _ref;
    final db = ref.read(databaseProvider);
    final clock = ref.read(clockProvider);
    final id = const Uuid().v7();
    final at = clock.nowUtc();
    final dist = fix != null && customer.hasPin ? distanceMeters(fix.lat, fix.lng, customer.row.lat!, customer.row.lng!) : null;
    await db.transaction(() async {
      await db.into(db.visits).insert(VisitsCompanion.insert(
            clientId: id,
            customerId: customer.id,
            checkInAt: at,
            outcome: outcome,
            lat: Value(fix?.lat),
            lng: Value(fix?.lng),
            accuracyM: Value(fix?.accuracyM),
            mock: Value(fix?.mock ?? false),
            distanceToPinM: Value(dist),
            note: Value(note),
            coWorkSessionId: Value(cowork?.id),
            coWorkParticipantIdsJson: Value(cowork == null ? null : jsonEncode([for (final m in cowork.partnersOf(ref.read(myUserIdProvider) ?? '')) m.userId])),
          ));
      await ref.read(outboxWriterProvider).enqueue(mutationId: id, entity: 'visit', payload: {
        'clientId': id,
        'customerId': customer.id,
        'checkInAt': at.toIso8601String(),
        'deviceTime': clock.deviceNowUtc().toIso8601String(),
        'outcome': outcome,
        ...geoFields(fix, geoReason ?? ref.read(locationEngineProvider).lastFailureReason),
        'source': 'manual',
        'coWorkSessionId': ?cowork?.id,
      });
      await ref.read(customerRepositoryProvider).applyLocalVisit(customer.id, at);
      if (note != null && note.trim().isNotEmpty) {
        // Note is its own entity, depending on the visit.
        final nid = const Uuid().v7();
        await db.into(db.notes).insert(NotesCompanion.insert(clientId: nid, customerId: customer.id, body: note.trim(), createdAt: at));
        await ref.read(outboxWriterProvider).enqueue(
          mutationId: nid,
          entity: 'note',
          dependsOn: [id],
          payload: {'clientId': nid, 'customerId': customer.id, 'text': note.trim(), 'category': 'general', 'visitClientId': id},
        );
      }
    });
    var photoSaved = true;
    if (photo != null) {
      // A frame the phone cannot read or store must not lose the visit or leave the screen waiting.
      try {
        final user = await ref.read(secureStoreProvider).read('session_user');
        final code = user == null ? '' : ((jsonDecode(user) as Map)['employeeCode'] ?? '').toString();
        final f = ref.read(fmtProvider);
        final wm = '${f.dateTime(at).replaceAll(RegExp('[^\\x00-\\x7F]'), '')} ${clock.businessDate()} $code ${fix == null ? '' : '${fix.lat.toStringAsFixed(5)},${fix.lng.toStringAsFixed(5)}'}';
        final processed = await processPhoto(photo, watermark: wm.trim());
        await ref.read(mediaServiceProvider).enqueue(photo: processed, kind: 'visit_photo', ownerEntity: 'visit', ownerClientId: id, fix: fix);
      } catch (_) {
        photoSaved = false;
      }
    }
    unawaited(ref.read(syncEngineProvider).kick(reason: 'visit'));
    return (id: id, photoSaved: photoSaved);
  }
}

final visitServiceProvider = Provider<VisitService>(VisitService.new);

final visitsForCustomerProvider = StreamProvider.family<List<VisitRow>, String>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.visits)..where((t) => t.customerId.equals(id))..orderBy([(t) => OrderingTerm.desc(t.checkInAt)])).watch();
});

/// My visits today, split single / co-work (FR-CW-005): visits I recorded,
/// plus partners' joint visits I took part in. Others' visits on my
/// customers do not count.
typedef VisitSplit = ({int solo, int coWork});

VisitSplit splitVisits(Iterable<VisitRow> rows, {required String? me}) {
  var solo = 0, joint = 0;
  for (final v in rows) {
    final mine = v.userId == null || v.userId == me;
    if (mine) {
      v.coWorkSessionId != null ? joint++ : solo++;
    } else if (v.coWorkSessionId != null && me != null && _ids(v.coWorkParticipantIdsJson).contains(me)) {
      joint++;
    }
  }
  return (solo: solo, coWork: joint);
}

List<String> _ids(String? json) => json == null ? const [] : (jsonDecode(json) as List).cast<String>();

/// Visits already on this phone for the customer since [dayStartUtc]: how many, and the latest check-in; null when none.
({int count, DateTime checkInAt})? sameDayVisits(List<VisitRow> rows, DateTime dayStartUtc) {
  final today = rows.where((v) => !v.checkInAt.isBefore(dayStartUtc)).toList();
  if (today.isEmpty) return null;
  final last = today.map((v) => v.checkInAt).reduce((a, b) => a.isAfter(b) ? a : b);
  return (count: today.length, checkInAt: last);
}

final todayVisitSplitProvider = StreamProvider<VisitSplit>((ref) {
  final db = ref.watch(databaseProvider);
  final me = ref.watch(myUserIdProvider);
  final start = parseBusinessDateUtcStart(ref.watch(businessDateProvider));
  return (db.select(db.visits)..where((t) => t.checkInAt.isBiggerOrEqualValue(start) & t.userName.isNull())).watch().map((rows) => splitVisits(rows, me: me));
});

final todayVisitCountProvider = Provider<AsyncValue<int>>((ref) => ref.watch(todayVisitSplitProvider).whenData((s) => s.solo + s.coWork));

/// Visit credit for targets (FR-CW-005): solo + joint × `cowork.visitCredit`
/// (0–1, default 1). Worked out on the phone so the Today card works
/// offline; the server's figure is the official one.
double visitCredit(VisitSplit s, num? weight) => s.solo + s.coWork * ((weight ?? 1).clamp(0, 1)).toDouble();

final todayVisitCreditProvider = Provider<double>((ref) {
  final s = ref.watch(todayVisitSplitProvider).value ?? (solo: 0, coWork: 0);
  return visitCredit(s, ref.watch(serverSettingsProvider)['cowork.visitCredit'] as num?);
});

DateTime parseBusinessDateUtcStart(String ymd) {
  final p = ymd.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]).subtract(const Duration(hours: 6));
}

/// Visit check-in (design guide §5.5).
class VisitScreen extends ConsumerStatefulWidget {
  const VisitScreen({super.key, required this.customerId});
  final String customerId;
  @override
  ConsumerState<VisitScreen> createState() => _VisitScreenState();
}

class _VisitScreenState extends ConsumerState<VisitScreen> {
  String? _outcome;
  Uint8List? _photo;
  final _note = TextEditingController();
  late Future<GeoFix?> _fix = _takeFix();
  bool _busy = false;

  /// Off duty: no fix is taken at all and the visit says why (`off_duty`); it is never held back for it (FR-M-108).
  bool _offDuty = false;

  Future<GeoFix?> _takeFix() async {
    final applies = ref.read(attendanceShownProvider);
    final may = visitMayTakeFix(
      attendanceApplies: applies,
      dayStatus: applies ? await _todayStatus() : null,
      trackDuringBreak: ref.read(serverSettingsProvider)['location.trackDuringBreak'] == true,
    );
    if (!may) {
      if (mounted) setState(() => _offDuty = true);
      return null;
    }
    if (_offDuty && mounted) setState(() => _offDuty = false);
    return ref.read(locationEngineProvider).currentFix();
  }

  /// Today's duty state from the phone's own attendance (works offline); null when it cannot be read.
  Future<String?> _todayStatus() async {
    try {
      return (await ref.read(todayAttendanceProvider.future).timeout(const Duration(seconds: 3))).status.name;
    } catch (_) {
      return ref.read(todayAttendanceProvider).value?.status.name;
    }
  }
  bool _joint = true; // joint visit when I have an accepted partner today

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    final bytes = await ref.read(photoCapturerProvider).capture(context);
    if (bytes != null) setState(() => _photo = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final c = ref.watch(customerProvider(widget.customerId)).value;
    if (c == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: Text(l.visitTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          Text(c.nameOf(lang), style: t.titleLarge),
          Text(c.code, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s16),
          FutureBuilder<GeoFix?>(
            future: _fix,
            builder: (context, s) {
              if (s.connectionState != ConnectionState.done) {
                return InfoBanner(icon: Icons.my_location_rounded, text: l.collectGpsSearching);
              }
              final g = s.data;
              if (g == null && _offDuty) return InfoBanner(key: const Key('visit-off-duty'), icon: Icons.work_off_rounded, text: l.visitOffDutyNoGps);
              if (g == null) return InfoBanner(icon: Icons.location_disabled_rounded, text: l.collectGpsNone, tone: BannerTone.warning);
              // FR-M-143: the grade with its ±m and, accuracy-aware, whether it is at the pin; never holds the visit back.
              return FixBanner(
                fix: g,
                pinLat: c.hasPin ? c.row.lat : null,
                pinLng: c.hasPin ? c.row.lng : null,
                radiusM: geofenceRadiusM(ref.read(serverSettingsProvider)),
              );
            },
          ),
          // FR-M-035: going back the same day is allowed (customer not home earlier) but said, so a second visit by mistake is noticed.
          if (sameDayVisits(ref.watch(visitsForCustomerProvider(widget.customerId)).value ?? const [], parseBusinessDateUtcStart(ref.watch(businessDateProvider))) case final earlier?) ...[
            const SizedBox(height: Space.s12),
            InfoBanner(icon: Icons.event_repeat_rounded, text: l.visitAlreadyToday(f.time(earlier.checkInAt), f.num(earlier.count)), tone: BannerTone.warning),
          ],
          if (ref.watch(coworkForVisitProvider) != null) ...[
            const SizedBox(height: Space.s12),
            CoworkVisitSwitch(value: _joint, onChanged: (v) => setState(() => _joint = v)),
          ],
          const SizedBox(height: Space.s20),
          Text(l.visitOutcome, style: t.titleSmall),
          const SizedBox(height: Space.s8),
          Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
            for (final o in visitOutcomes)
              ChoiceChip(
                selected: _outcome == o,
                avatar: Icon(outcomeIcon(o), size: 18),
                showCheckmark: false,
                label: Text(outcomeLabel(l, o)),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _outcome = o);
                },
              ),
          ]),
          const SizedBox(height: Space.s20),
          if (_photo == null)
            OutlinedButton.icon(onPressed: _takePhoto, icon: const Icon(Icons.photo_camera_rounded), label: Text(l.visitTakePhoto))
          else
            ClipRRect(
              borderRadius: Radii.brXl,
              child: Stack(children: [
                Image.memory(_photo!, height: 200, width: double.infinity, fit: BoxFit.cover),
                Positioned(
                  right: Space.s8,
                  bottom: Space.s8,
                  child: FilledButton.tonalIcon(onPressed: _takePhoto, icon: const Icon(Icons.refresh_rounded), label: Text(l.visitRetake)),
                ),
              ]),
            ),
          const SizedBox(height: Space.s4),
          Text(l.visitCameraOnly, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s16),
          TextField(controller: _note, maxLines: 3, maxLength: 2000, decoration: InputDecoration(hintText: l.noteHint, labelText: l.actionNote)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s16),
          child: FilledButton(
            onPressed: _outcome == null || _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    final fix = await _fix;
                    // FR-M-090: tracking.requireLocationForActions — no visit without a location; a new fix is
                    // looked for after the staff member fixed the cause.
                    if (!context.mounted) return;
                    if (!_offDuty && !await allowActionWithFix(context, ref, fix)) {
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _fix = _takeFix();
                        });
                      }
                      return;
                    }
                    // FR-M-043: far from the customer's pin → ask once, never block.
                    // FR-M-143: asked in the same cases as before; a rough fix says "about … ±m".
                    final radius = geofenceRadiusM(ref.read(serverSettingsProvider));
                    final far = farFromPinM(fix: fix, pinLat: c.hasPin ? c.row.lat : null, pinLng: c.hasPin ? c.row.lng : null, radiusM: radius);
                    if (far != null) {
                      if (!context.mounted) return;
                      if (!await confirmFarFromPinFor(context, f, fix: fix!, distanceM: far, radiusM: radius)) {
                        if (mounted) setState(() => _busy = false);
                        return;
                      }
                    }
                    final cowork = _joint ? ref.read(coworkForVisitProvider) : null;
                    final VisitSaved saved;
                    try {
                      saved = await recordVisit(ref, customer: c, outcome: _outcome!, fix: fix, geoReason: _offDuty ? 'off_duty' : null, photo: _photo, note: _note.text, cowork: cowork);
                    } catch (_) {
                      // Nothing was saved: say so and give the button back (it used to spin for ever).
                      if (!context.mounted) return;
                      setState(() => _busy = false);
                      showAppSnack(context, l.errorGeneric, icon: Icons.error_outline_rounded);
                      return;
                    }
                    if (!context.mounted) return;
                    showAppSnack(context, saved.photoSaved ? l.visitSaved : l.visitSavedNoPhoto, icon: saved.photoSaved ? Icons.check_circle_rounded : Icons.warning_amber_rounded);
                    if (_outcome == 'paid' || _outcome == 'partial_paid') {
                      context.pushReplacement('/collect/${c.id}');
                    } else if (_outcome == 'promised') {
                      context.pop('promise');
                    } else {
                      context.pop();
                    }
                  },
            // FR-M-096: a spinner while the visit waits for the location and is saved.
            child: BusyLabel(busy: _busy, label: l.actionSave),
          ),
        ),
      ),
    );
  }
}

Stream<List<VisitRow>> watchVisitsFor(WidgetRef ref, String customerId) {
  final db = ref.read(databaseProvider);
  return (db.select(db.visits)..where((t) => t.customerId.equals(customerId))..orderBy([(t) => OrderingTerm.desc(t.checkInAt)])).watch();
}

/// "with A, B" for a joint visit: partners other than me (the recorder is
/// shown separately as "recorded by").
String? coworkWithText(AppLocalizations l, VisitRow v, Map<String, String> names, String? me) {
  final others = [for (final id in _ids(v.coWorkParticipantIdsJson)) if (id != me && id != v.userId) id].map((id) => names[id]).nonNulls.toSet().toList();
  return others.isEmpty ? null : l.timelineCoworkWith(others.join(', '));
}

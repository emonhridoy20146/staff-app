import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../api/api_models.dart';
import '../api/field_api.dart';
import '../db/app_database.dart';
import '../time/clock.dart';
import 'backoff.dart';
import 'device_state.dart';
import 'fresh_pull.dart';
import 'outbox.dart' show moneyMutationEntities;
import 'sync_handlers.dart';

/// Snapshot of what the server sends alongside pull pages.
class ServerSnapshot {
  const ServerSnapshot({this.permissions, this.flags, this.settings, this.cash, this.target, this.attendanceRequired});
  final List<String>? permissions;
  final bool? attendanceRequired;
  final Map<String, bool>? flags;
  final Json? settings;
  final CashPositionDto? cash;
  final MyTarget? target;
}

enum SyncPhase { idle, bootstrapping, pushing, pulling }

/// What a snapshot (first login, full resync) has downloaded so far (FR-M-094). Honest by construction: the server
/// sends no totals, so the fraction is the share of the snapshot's entity stages already passed, in the order the
/// contract fixes for GET /sync/bootstrap, and the counts are the records actually stored. 1 only on the last page.
class BootstrapProgress {
  const BootstrapProgress({this.counts = const {}, this.current, this.done = false});

  /// The snapshot's entities in the order the server sends them (contract 1.9.1 + task since 1.20.0).
  static const stages = ['attendance_day', 'cowork_session', 'customer', 'location_proposal', 'promise', 'visit', 'task'];

  /// Records stored per entity, in the order they arrived.
  final Map<String, int> counts;

  /// The entity of the last page (being loaded); null before the first page.
  final String? current;
  final bool done;

  double get fraction {
    if (done) return 1;
    final i = current == null ? -1 : stages.indexOf(current!);
    return i <= 0 ? 0 : i / stages.length;
  }

  /// The records stored so far, every entity together ("ডাউনলোড চলছে 1,240").
  int get total => counts.values.fold(0, (a, b) => a + b);

  Json toJson() => {'counts': counts, 'current': current};

  static BootstrapProgress fromJson(Object? j) {
    if (j is! Map) return const BootstrapProgress();
    return BootstrapProgress(
      counts: {for (final e in ((j['counts'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num?)?.toInt() ?? 0},
      current: j['current'] as String?,
    );
  }

  BootstrapProgress add(Iterable<String> entities, {required bool last}) {
    final next = Map<String, int>.of(counts);
    String? cur = current;
    for (final e in entities) {
      next[e] = (next[e] ?? 0) + 1;
      // Only a later stage moves the bar on; an entity outside the known order only adds to its count.
      final i = stages.indexOf(e);
      if (i >= 0 && (cur == null || i > stages.indexOf(cur))) cur = e;
    }
    return BootstrapProgress(counts: next, current: cur, done: last);
  }
}

class SyncStatus {
  const SyncStatus({
    this.phase = SyncPhase.idle,
    this.online = true,
    this.lastSuccessAt,
    this.lastErrorCode,
    this.bootstrapProgress,
    this.bootstrap,
    this.lastErrorKind,
  });
  final SyncPhase phase;
  final bool online;
  final DateTime? lastSuccessAt;
  final String? lastErrorCode;

  /// Why the last run failed (no connection, the server too slow, a server problem, a refusal); null when it did not.
  final ApiFailureKind? lastErrorKind;

  /// 0..1 while bootstrapping ([BootstrapProgress.fraction]), else null.
  final double? bootstrapProgress;

  /// FR-M-094: what the snapshot has stored so far, while bootstrapping; else null.
  final BootstrapProgress? bootstrap;

  bool get running => phase != SyncPhase.idle;

  SyncStatus copyWith({
    SyncPhase? phase,
    bool? online,
    DateTime? lastSuccessAt,
    String? lastErrorCode,
    ApiFailureKind? lastErrorKind,
    bool clearError = false,
    double? bootstrapProgress,
    BootstrapProgress? bootstrap,
  }) =>
      SyncStatus(
        bootstrap: bootstrap,
        lastErrorKind: clearError ? null : (lastErrorKind ?? this.lastErrorKind),
        phase: phase ?? this.phase,
        online: online ?? this.online,
        lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
        lastErrorCode: clearError ? null : (lastErrorCode ?? this.lastErrorCode),
        bootstrapProgress: bootstrapProgress,
      );
}

/// Offline sync engine (04-architecture §5).
///
/// * Push: outbox FIFO by createdAt, honouring `dependsOn`, batches ≤ 50.
///   applied/replayed → done; conflict → done + entity shows conflict;
///   rejected → failed (stays visible in Problems, never deleted);
///   rejected + retryable → pending again with backoff (1.5.0);
///   network/5xx → pending with exponential backoff.
/// * Pull: cursor loop until hasMore=false; one transaction per page;
///   cursor saved after commit; 410 → bootstrap (outbox untouched).
class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required FieldApi api,
    required Clock clock,
    required SyncHandlerRegistry handlers,
    required String deviceId,
    required void Function(ServerSnapshot) onSnapshot,
    Backoff? backoff,
    Future<DeviceState> Function()? deviceState,
    this.batchSize = 50,
    this.snapshotRetryDelays = const [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 10)],
  })  : _db = db,
        _deviceState = deviceState,
        _api = api,
        _clock = clock,
        _handlers = handlers,
        _deviceId = deviceId,
        _onSnapshot = onSnapshot,
        _backoff = backoff ?? Backoff();

  final AppDatabase _db;
  final FieldApi _api;
  final Clock _clock;
  final SyncHandlerRegistry _handlers;
  final String _deviceId;
  final void Function(ServerSnapshot) _onSnapshot;
  final Backoff _backoff;
  final int batchSize;

  /// Waits before each retry of a snapshot page that timed out, met a 5xx or had no connection (then the run
  /// stops and the next kick continues from the saved cursor).
  final List<Duration> snapshotRetryDelays;

  /// The phone's state, reported with every push and pull (contract 1.57.0, FR-M-089). Never fails a sync.
  final Future<DeviceState> Function()? _deviceState;

  Future<DeviceState?> _readDeviceState() async {
    final f = _deviceState;
    if (f == null) return null;
    try {
      return await f();
    } catch (_) {
      return null;
    }
  }

  final _status = StreamController<SyncStatus>.broadcast();
  SyncStatus _current = const SyncStatus();
  Future<void>? _running;
  bool _again = false;

  /// FR-M-088: the next pull asks the server for a short ERP sync first (`fresh=true`); set only by [freshSync].
  bool _freshWanted = false;
  ErpSyncOutcome? _freshOutcome;

  Stream<SyncStatus> get status => _status.stream;
  SyncStatus get current => _current;

  void _emit(SyncStatus s) {
    _current = s;
    if (!_status.isClosed) _status.add(s);
  }

  /// Completes when the run under way (if any) has finished, without asking for another one.
  Future<void> get idle async {
    while (_running != null) {
      await _running;
    }
  }

  /// Request a sync. Coalesces concurrent requests into one run (+1 rerun).
  Future<void> kick({String reason = 'manual'}) {
    if (_disposed) return Future<void>.value();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    final run = _run().whenComplete(() => _running = null);
    _running = run;
    return run;
  }

  Future<void> _run() async {
    do {
      _again = false;
      try {
        await _releaseStaleSending();
        final meta = await _meta();
        if (!meta.bootstrapDone || await _db.kvGet(_snapshotKey) != _snapshotFormat) {
          // What the user did goes up before any snapshot, whether it is the first, a paused one or a fresh one
          // after an app update: money never waits behind a download (owner report 2026-12-03, a collection
          // "waiting to upload" while the phone only said "syncing"). Nothing in the outbox → no request.
          if (await _hasDuePending()) {
            _emit(_current.copyWith(phase: SyncPhase.pushing));
            try {
              await pushAll();
            } on ApiException catch (e) {
              // FR-M-163: kept with its backoff; a refused queue never holds back the download.
              if (e.isOffline) rethrow;
            }
          }
          await bootstrap();
        }
        _emit(_current.copyWith(phase: SyncPhase.pushing));
        // FR-M-163 (production bug 2026-12-16): a push error used to end the run before the pull, so a phone whose
        // queue the server kept refusing as a whole never pulled again (Home refresh stayed old; the customer page,
        // its own request, was fresh). The queue keeps its items with their backoff; the pull runs anyway and the
        // push error is reported after it. No connection at all ends the run as before.
        ApiException? pushError;
        try {
          await pushAll();
        } on ApiException catch (e) {
          if (e.isOffline) rethrow;
          pushError = e;
        }
        _emit(_current.copyWith(phase: SyncPhase.pulling));
        await pullAll();
        if (_disposed) return;
        await _retrySkipped();
        if (_disposed) return;
        if (pushError != null) throw pushError;
        final now = _clock.nowUtc();
        await _updateMeta(SyncMetaCompanion(lastSuccessAt: Value(now), lastError: const Value(null)));
        _emit(_current.copyWith(phase: SyncPhase.idle, online: true, lastSuccessAt: now, clearError: true));
      } on ApiException catch (e) {
        if (!e.isOffline) await _pushLateWork();
        await _updateMeta(SyncMetaCompanion(lastError: Value(e.code)));
        // Only a missing connection is "offline": a timeout or a 5xx means the server was reached (or is just slow)
        // and the outbox retries it anyway (owner report 2026-12-03, mobile data shown as offline).
        _emit(_current.copyWith(phase: SyncPhase.idle, online: !e.isOffline, lastErrorCode: e.code, lastErrorKind: e.kind));
        return;
      } catch (e) {
        // Anything else (an answer the phone cannot read, a local storage error) used to leave the phase at
        // "bootstrapping" with no error: the first download stood on "সংযোগ হচ্ছে… ০%" for ever, with no retry
        // (owner report 2026-12-05). Now it is an error like any other, shown with "আবার চেষ্টা".
        // Stopped (sign-out, the database closed): nothing is left to report to.
        if (_disposed) return;
        debugPrint('sync: run failed: $e');
        try {
          await _updateMeta(const SyncMetaCompanion(lastError: Value(clientErrorCode)));
        } catch (_) {
          // The database itself failing: the status below still ends the spinner.
        }
        _emit(_current.copyWith(phase: SyncPhase.idle, lastErrorCode: clientErrorCode, lastErrorKind: ApiFailureKind.client));
        return;
      }
    } while (_again && !_disposed);
  }

  /// Something was saved while this run was under way ([kick] only set [_again]) and the run then failed, e.g. a
  /// pull page timed out: the loop ends, and what was saved used to wait for some later kick although the server
  /// can be reached (study 2026-12-12, FR-M-114). It is sent now, once; a failure leaves it queued with its
  /// backoff as always.
  Future<void> _pushLateWork() async {
    if (!_again || _disposed) return;
    _again = false;
    try {
      if (await _hasDuePending()) await pushAll();
    } catch (_) {
      // Still queued; the next run sends it.
    }
  }

  Future<SyncMetaRow> _meta() async {
    final row = await (_db.select(_db.syncMeta)..where((t) => t.id.equals(1))).getSingleOrNull();
    if (row != null) return row;
    await _db.into(_db.syncMeta).insert(SyncMetaCompanion.insert());
    return (await (_db.select(_db.syncMeta)..where((t) => t.id.equals(1))).getSingle());
  }

  Future<void> _updateMeta(SyncMetaCompanion c) async {
    await _meta();
    await (_db.update(_db.syncMeta)..where((t) => t.id.equals(1))).write(c);
  }

  // ── push ────────────────────────────────────────────────────────────────

  /// Sends all eligible pending mutations. Returns number of items sent.
  Future<int> pushAll() async {
    var sent = 0;
    while (true) {
      final batch = await _nextBatch();
      if (batch.isEmpty) break;
      await _pushBatch(batch);
      sent += batch.length;
      if (batch.length < batchSize) break;
    }
    if (sent > 0) await _updateMeta(SyncMetaCompanion(lastPushAt: Value(_clock.nowUtc())));
    return sent;
  }

  /// A run never starts while a batch of this process is in flight ([kick] runs one at a time), so a row still
  /// "sending" here was left by a run that never finished: the app was closed or killed mid-request, or the
  /// phone installed an update. It was never picked up again, and the item stood "waiting to upload" for ever
  /// (owner report 2026-12-12). It goes back to pending with the same mutation id; the server dedupes a repeat.
  Future<void> _releaseStaleSending() async {
    await (_db.update(_db.outbox)..where((t) => t.state.equals('sending'))).write(
      const OutboxCompanion(state: Value('pending'), nextAttemptAt: Value(null)),
    );
  }

  static const _unsentStates = ['held', 'pending', 'sending'];

  Future<List<OutboxRow>> _nextBatch() async {
    final now = _clock.nowUtc();
    final candidates = await (_db.select(_db.outbox)
          ..where((t) => t.state.equals('pending') & (t.nextAttemptAt.isNull() | t.nextAttemptAt.isSmallerOrEqualValue(now)))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.mutationId)]))
        // Every due item, not only the oldest few: a long run of items still waiting for something must never
        // keep later, independent work from going up (owner 2026-12-12: one task must not wait for another).
        .get();
    if (candidates.isEmpty) return const [];

    // dependsOn: a mutation waits only while a dependency is still to be sent (held, pending, sending). Once the
    // dependency is done, refused (failed) or gone, it goes: a refused item never holds the ones after it for
    // ever; the server answers for each on its own and a refusal shows in Problems. Items in the same batch
    // are allowed if the dependency comes earlier in it (server applies in order).
    final depIds = <String>{for (final c in candidates) ...(jsonDecode(c.dependsOnJson) as List).cast<String>()};
    final notDone = <String>{};
    final ids = depIds.toList();
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      final rows = await (_db.select(_db.outbox)..where((t) => t.mutationId.isIn(chunk) & t.state.isIn(_unsentStates))).get();
      notDone.addAll(rows.map((r) => r.mutationId));
    }
    final out = <OutboxRow>[];
    final inBatch = <String>{};
    for (final c in candidates) {
      final deps = (jsonDecode(c.dependsOnJson) as List).cast<String>();
      final ok = deps.every((d) => !notDone.contains(d) || inBatch.contains(d));
      if (!ok) continue;
      out.add(c);
      inBatch.add(c.mutationId);
      if (out.length == batchSize) break;
    }
    return out;
  }

  Future<void> _pushBatch(List<OutboxRow> batch) async {
    final ids = batch.map((b) => b.mutationId).toList();
    await (_db.update(_db.outbox)..where((t) => t.mutationId.isIn(ids))).write(const OutboxCompanion(state: Value('sending')));
    final meta = await _meta();
    final state = await _readDeviceState();
    SyncPushResponse res;
    try {
      res = await _api.syncPush(
        deviceId: _deviceId,
        lastPullCursor: meta.pullCursor,
        deviceState: state?.toJson(),
        mutations: [
          for (final m in batch)
            SyncMutation(
              mutationId: m.mutationId,
              entity: m.entity,
              op: m.op,
              payload: jsonDecode(m.payloadJson) as Json,
              createdAt: m.createdAt,
            ),
        ],
      );
    } on ApiException catch (e) {
      // Whole request failed: nothing is lost, everything goes back to
      // pending with backoff. Same ids are re-sent → server dedupes.
      await _db.transaction(() async {
        for (final m in batch) {
          final attempts = m.attempts + 1;
          await (_db.update(_db.outbox)..where((t) => t.mutationId.equals(m.mutationId))).write(
            OutboxCompanion(
              state: const Value('pending'),
              attempts: Value(attempts),
              nextAttemptAt: Value(_clock.nowUtc().add(_backoff.delayFor(attempts))),
              lastError: Value(e.code),
            ),
          );
        }
      });
      rethrow;
    } catch (_) {
      // Anything else (an answer the phone cannot read): back to pending as well, never left as "sending".
      await _db.transaction(() async {
        for (final m in batch) {
          final attempts = m.attempts + 1;
          await (_db.update(_db.outbox)..where((t) => t.mutationId.equals(m.mutationId))).write(
            OutboxCompanion(
              state: const Value('pending'),
              attempts: Value(attempts),
              nextAttemptAt: Value(_clock.nowUtc().add(_backoff.delayFor(attempts))),
              lastError: const Value(clientErrorCode),
            ),
          );
        }
      });
      rethrow;
    }
    if (res.serverTime != null) _clock.syncWithServer(res.serverTime!);

    final byId = {for (final r in res.results) r.mutationId: r};
    await _db.transaction(() async {
      for (final m in batch) {
        final r = byId[m.mutationId];
        if (r == null) {
          // Server did not answer for this item: retry later.
          final attempts = m.attempts + 1;
          await (_db.update(_db.outbox)..where((t) => t.mutationId.equals(m.mutationId))).write(
            OutboxCompanion(
              state: const Value('pending'),
              attempts: Value(attempts),
              nextAttemptAt: Value(_clock.nowUtc().add(_backoff.delayFor(attempts))),
              lastError: const Value('NO_RESULT'),
            ),
          );
          continue;
        }
        if (r.result == 'rejected' && r.retryable) {
          // Transient server failure (1.5.0): stays pending, same id later.
          final attempts = m.attempts + 1;
          await (_db.update(_db.outbox)..where((t) => t.mutationId.equals(m.mutationId))).write(
            OutboxCompanion(
              state: const Value('pending'),
              attempts: Value(attempts),
              nextAttemptAt: Value(_clock.nowUtc().add(_backoff.delayFor(attempts))),
              lastError: Value(r.error?.code ?? 'RETRYABLE'),
            ),
          );
          continue;
        }
        final done = r.result == 'applied' || r.result == 'replayed' || r.result == 'conflict';
        if (r.entityId != null) {
          await _db.into(_db.idMap).insertOnConflictUpdate(
                IdMapCompanion.insert(clientId: m.mutationId, entity: m.entity, serverId: r.entityId!),
              );
        }
        await (_db.update(_db.outbox)..where((t) => t.mutationId.equals(m.mutationId))).write(
          OutboxCompanion(
            state: Value(done ? 'done' : 'failed'),
            attempts: Value(m.attempts + 1),
            result: Value(r.result),
            doneAt: Value(done ? _clock.nowUtc() : null),
            lastError: Value(r.error == null ? r.conflictCode : '${r.error!.code}: ${r.error!.detail ?? r.error!.title}'),
          ),
        );
        // A feature's own bookkeeping must not undo the answers of the whole batch: thrown here, it rolled the
        // transaction back and every item of the batch was sent again on each run, for ever (FR-M-114).
        try {
          await _handlers.pushFor(m.entity)?.onResult(_db, m, r);
        } catch (e) {
          debugPrint('sync: onResult of ${m.entity} ${m.mutationId} failed: $e');
        }
      }
    });
    // FR-M-117 (contract 1.83.0): the server's cash after this batch, right after the rows that it now counts
    // are marked sent. Cash in hand is the server's figure plus what is not sent yet; with only a pull carrying
    // the figure, a push that went through and a pull that did not left money counted twice or not at all (a
    // deposit "came back" until the next good pull).
    if (res.cash != null && !_disposed) _onSnapshot(ServerSnapshot(cash: res.cash));
  }

  /// Puts a failed (rejected) mutation back in the queue — used by
  /// edit-and-resubmit for non-money items. Money items stay failed until a
  /// manager acts (never silently retried with changed content).
  Future<void> retryFailed(String mutationId) async {
    // A refused deposit is never sent again as it was: its collections are back in hand and the cash has changed
    // since (FR-M-059); the staff member deposits again.
    await (_db.update(_db.outbox)..where((t) => t.mutationId.equals(mutationId) & t.state.equals('failed') & t.entity.isNotValue('deposit'))).write(
      const OutboxCompanion(state: Value('pending'), nextAttemptAt: Value(null)),
    );
    unawaited(kick(reason: 'retry'));
  }

  /// Owner request 2026-12-12 (FR-M-111, ADR-M62): the user deletes a refused item by hand from the sync centre.
  /// Only a refused (failed) item, never one still waiting, and never money ([moneyMutationEntities]): those stay
  /// until a manager acts. The row is kept as `discarded` — never sent, never counted — so the phone still holds
  /// what was dropped. True when the item was discarded.
  Future<bool> discardFailed(String mutationId) async {
    final n = await (_db.update(_db.outbox)
          ..where((t) => t.mutationId.equals(mutationId) & t.state.equals('failed') & t.entity.isNotIn(moneyMutationEntities)))
        .write(OutboxCompanion(state: const Value('discarded'), doneAt: Value(_clock.nowUtc())));
    return n > 0;
  }

  /// Retry everything now (manual "Sync now" clears backoff).
  Future<void> syncNow() async {
    await (_db.update(_db.outbox)..where((t) => t.state.equals('pending'))).write(const OutboxCompanion(nextAttemptAt: Value(null)));
    await kick(reason: 'manual');
  }

  /// Pull-to-refresh on Home and the customer list (FR-M-088, contract 1.56.0): "Sync now", but the first pull
  /// page carries `fresh=true`, so the server syncs from the ERP before answering. Only for the user's pull
  /// gesture; the periodic and push-started syncs never send it. Never blocks: the phone's data stays usable,
  /// offline answers [FreshPullKind.offline], and the ERP being down still brings the normal pull.
  Future<FreshPullResult> freshSync() async {
    _freshWanted = true;
    _freshOutcome = null;
    try {
      await syncNow();
    } finally {
      _freshWanted = false;
    }
    return classifyFreshPull(erp: _freshOutcome, online: _current.online, errorCode: _current.lastErrorCode);
  }

  /// When the server last finished an ERP sync, as the last fresh pull said (FR-M-088; Home header).
  Stream<DateTime?> watchErpLastSyncAt() => _db.kvWatch(erpLastSyncKey).map(_decodeTime);

  Future<DateTime?> erpLastSyncAt() async => _decodeTime(await _db.kvGet(erpLastSyncKey));

  static const erpLastSyncKey = 'sync.erpLastSyncAt';

  static DateTime? _decodeTime(String? json) {
    final v = json == null ? null : jsonDecode(json);
    return v is String ? DateTime.tryParse(v)?.toUtc() : null;
  }

  // ── pull ────────────────────────────────────────────────────────────────

  Future<void> pullAll() async {
    var meta = await _meta();
    var cursor = meta.pullCursor;
    if (cursor == null) {
      await bootstrap();
      return;
    }
    // Only the first page of the pull asks for the ERP sync; the rest is the normal change feed.
    var fresh = _freshWanted;
    _freshWanted = false;
    final state = (await _readDeviceState())?.toQuery() ?? const <String, String>{};
    while (!_disposed) {
      SyncPullResponse page;
      try {
        page = await _api.syncPull(cursor!, fresh: fresh, deviceState: state);
      } on ApiException catch (e) {
        if (e.statusCode == 410) {
          await bootstrap(restart: true);
          return;
        }
        rethrow;
      }
      await _applyPage(page);
      if (fresh) {
        fresh = false;
        final erp = page.erpSync;
        _freshOutcome = erp;
        if (erp?.lastSyncAt case final at?) await _db.kvSet(erpLastSyncKey, jsonEncode(at.toIso8601String()));
      }
      cursor = page.nextCursor;
      if (!page.hasMore) break;
    }
    meta = await _meta();
  }

  /// Paged snapshot of the whole scope (first login, 410). Keeps the outbox.
  ///
  /// Owner report 2026-12-03 (first login stuck on "connecting", then a network error): each page is retried with
  /// [snapshotRetryDelays] on a timeout, a 5xx or a lost connection; the cursor and the counts are saved after
  /// every page, so a retry, a killed app or the next kick continue where the download stopped instead of
  /// starting again. After the first page (permissions, flags, settings, today's attendance) the app may be used
  /// ([snapshotEssentialsIn]); the rest continues in the background. [restart] (a 410) starts over.
  Future<void> bootstrap({bool restart = false}) async {
    if (restart) {
      await _clearSnapshotResume();
      // FR-M-128: a 410 snapshot also removes what the server no longer sends (the deletes the phone missed).
      await _db.kvSet(_sweepKey, 'true');
      await _db.kvDelete(_seenKey);
    }
    final sweeping = await _db.kvGet(_sweepKey) == 'true';
    final seen = sweeping ? _seenFromJson(_decode(await _db.kvGet(_seenKey))) : <String, Set<String>>{};
    String? cursor = await _savedSnapshotCursor();
    var progress = cursor == null ? const BootstrapProgress() : BootstrapProgress.fromJson(_decode(await _db.kvGet(_snapshotProgressKey)));
    _emit(_current.copyWith(phase: SyncPhase.bootstrapping, bootstrapProgress: progress.fraction, bootstrap: progress));
    var resumed = cursor != null;
    while (!_disposed) {
      SyncPullResponse page;
      try {
        page = await _snapshotPage(cursor);
      } on ApiException catch (e) {
        // A saved cursor the server no longer takes (a new server, an old format): start over once.
        if (resumed && e.statusCode == 400) {
          resumed = false;
          await _clearSnapshotResume();
          cursor = null;
          progress = const BootstrapProgress();
          seen.clear();
          await _db.kvDelete(_seenKey);
          continue;
        }
        rethrow;
      }
      resumed = false;
      await _applyPage(page, bootstrap: true);
      if (sweeping) {
        for (final c in page.changes) {
          if (c.op != 'delete' && _handlers.pullFor(c.entity) is SnapshotSweepable) (seen[c.entity] ??= {}).add(c.id);
        }
        await _db.kvSet(_seenKey, jsonEncode({for (final e in seen.entries) e.key: e.value.toList()}));
      }
      await _pushDuringSnapshot();
      final last = !page.hasMore || page.bootstrapCursor == null;
      progress = progress.add([for (final c in page.changes) if (c.op != 'delete') c.entity], last: last);
      cursor = page.bootstrapCursor;
      if (!last) {
        await _db.kvSet(_snapshotCursorKey, jsonEncode(cursor));
        await _db.kvSet(_snapshotProgressKey, jsonEncode(progress.toJson()));
        await _db.kvSet(snapshotEssentialsKey, 'true');
      }
      _emit(_current.copyWith(phase: SyncPhase.bootstrapping, bootstrapProgress: progress.fraction, bootstrap: progress));
      if (last) break;
    }
    // Stopped part-way (disposed): the saved cursor stays, so the next run continues; never marked done here.
    if (_disposed) return;
    if (sweeping) {
      removedAfterResync += await _sweepUnseen(seen);
      await _db.kvDelete(_sweepKey);
      await _db.kvDelete(_seenKey);
    }
    await _updateMeta(const SyncMetaCompanion(bootstrapDone: Value(true)));
    await _db.kvSet(_snapshotKey, _snapshotFormat);
    await _clearSnapshotResume();
  }

  /// Rows removed by the last full resyncs (FR-M-128; tests and diagnostics).
  int removedAfterResync = 0;

  /// FR-M-128: after a complete 410 snapshot, each stored row of a [SnapshotSweepable] entity the snapshot did not
  /// send is deleted through its handler (which keeps a row with unsent work). Only after the last page: a snapshot
  /// stopped part-way removes nothing.
  Future<int> _sweepUnseen(Map<String, Set<String>> seen) async {
    var n = 0;
    for (final entity in _handlers.pullEntities) {
      final h = _handlers.pullFor(entity);
      if (h == null || h is! SnapshotSweepable) continue;
      final gone = (await (h as SnapshotSweepable).storedServerIds(_db)).difference(seen[entity] ?? const {});
      for (final id in gone) {
        try {
          await _db.transaction(() => h.delete(_db, id, reason: 'resync'));
          n++;
        } catch (e) {
          debugPrint('sync: resync could not remove $entity $id: $e');
        }
      }
    }
    return n;
  }

  static Map<String, Set<String>> _seenFromJson(Object? json) => {
        if (json is Map)
          for (final e in json.entries)
            if (e.value is List) '${e.key}': {for (final id in e.value as List) '$id'},
      };

  static const _sweepKey = 'sync.snapshotSweep';
  static const _seenKey = 'sync.snapshotSeen';

  Future<bool> _hasDuePending() async {
    final now = _clock.nowUtc();
    final row = await (_db.select(_db.outbox)
          ..where((t) => t.state.equals('pending') & (t.nextAttemptAt.isNull() | t.nextAttemptAt.isSmallerOrEqualValue(now)))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  /// A long snapshot (thousands of customers) takes minutes: a collection saved meanwhile goes up after the
  /// current page instead of after the whole download. A failed push is already back in the outbox with backoff
  /// ([_pushBatch]), so the download carries on.
  Future<void> _pushDuringSnapshot() async {
    if (_disposed || !await _hasDuePending()) return;
    try {
      await pushAll();
    } on ApiException {
      // Kept pending with backoff; the next run sends it.
    }
  }

  Future<SyncPullResponse> _snapshotPage(String? cursor) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await _api.syncBootstrap(cursor: cursor);
      } on ApiException catch (e) {
        if (!e.isNetwork || attempt >= snapshotRetryDelays.length) rethrow;
        await Future<void>.delayed(snapshotRetryDelays[attempt]);
      }
    }
  }

  /// True while a snapshot is under way and its first page is in: the app can be used, the rest is downloading.
  Future<bool> snapshotEssentialsIn() async => await _db.kvGet(snapshotEssentialsKey) == 'true';

  /// Watches [snapshotEssentialsIn] (the Home download chip).
  Stream<bool> watchSnapshotUnderWay() => _db.kvWatch(snapshotEssentialsKey).map((v) => v == 'true');

  /// What the unfinished snapshot has stored so far (saved after each page).
  Stream<BootstrapProgress> watchSnapshotProgress() => _db.kvWatch(_snapshotProgressKey).map((v) => BootstrapProgress.fromJson(_decode(v)));

  Future<String?> _savedSnapshotCursor() async {
    final v = _decode(await _db.kvGet(_snapshotCursorKey));
    return v is String && v.isNotEmpty ? v : null;
  }

  Future<void> _clearSnapshotResume() async {
    await _db.kvDelete(_snapshotCursorKey);
    await _db.kvDelete(_snapshotProgressKey);
    await _db.kvDelete(snapshotEssentialsKey);
  }

  static Object? _decode(String? json) {
    if (json == null) return null;
    try {
      return jsonDecode(json);
    } catch (_) {
      return null;
    }
  }

  static const _snapshotCursorKey = 'sync.snapshotCursor';
  static const _snapshotProgressKey = 'sync.snapshotProgress';

  /// Set after the snapshot's first page, removed when it is complete (session: the app may be used).
  static const snapshotEssentialsKey = 'sync.snapshotEssentials';

  /// Until 0.12.4 a snapshot page was read like a pull page and its customers were never stored, so a phone
  /// held only customers that changed later (an assignment, a pin). A phone without this mark takes one fresh
  /// snapshot; bootstrap only upserts, so the outbox and everything unsynced stay as they are.
  static const _snapshotKey = 'sync.snapshotFormat';
  // "3" (FR-M-163, 2026-12-16): one full snapshot after this update, so phones whose pull stalled behind a refused
  // push or skipped a row get every customer as the server has it now. Upserts only: the outbox stays.
  static const _snapshotFormat = '"3"';

  Future<void> _applyPage(SyncPullResponse page, {bool bootstrap = false}) async {
    if (page.serverTime != null) _clock.syncWithServer(page.serverTime!);
    final skipped = <String>[];
    await _db.transaction(() async {
      for (final c in page.changes) {
        final h = _handlers.pullFor(c.entity);
        if (h == null) continue; // entity of a disabled / unknown feature
        // Owner report 2026-12-05 (fresh installs stuck on "সংযোগ হচ্ছে… ০%"): one server record the phone cannot
        // store must not stop the whole download. It is skipped (server data, never unsynced local data) and counted.
        try {
          if (c.op == 'delete') {
            await h.delete(_db, c.id, reason: c.reason);
          } else if (c.data != null) {
            await h.upsert(_db, c.id, c.data!);
          }
        } catch (e) {
          skippedRecords++;
          skipped.add('${c.entity}:${c.id}');
          debugPrint('sync: skipped ${c.entity} ${c.id}: $e');
        }
      }
      // FR-M-163: the cursor moves past a record the phone could not store, so it was never sent again and stayed
      // old until someone opened it. It is remembered (with the cursor, in the same transaction) and fetched again
      // on its own after the pull ([_retrySkipped]).
      if (skipped.isNotEmpty) await _rememberSkipped(skipped);
      await _updateMeta(
        SyncMetaCompanion(
          pullCursor: Value(page.nextCursor.isEmpty ? null : page.nextCursor),
          lastPullAt: Value(_clock.nowUtc()),
          serverOffsetMs: Value(_clock.serverOffset.inMilliseconds),
        ),
      );
    });
    if (_disposed) return;
    if (page.permissions != null || page.flags != null || page.settings != null || page.cash != null || page.target != null || page.attendanceRequired != null) {
      _onSnapshot(ServerSnapshot(permissions: page.permissions, flags: page.flags, settings: page.settings, cash: page.cash, target: page.target, attendanceRequired: page.attendanceRequired));
    }
  }

  /// Purges `done` outbox rows older than 7 days (docs/06 §2).
  Future<int> purgeDone() => (_db.delete(_db.outbox)
        ..where((t) => t.state.equals('done') & t.doneAt.isSmallerThanValue(_clock.nowUtc().subtract(const Duration(days: 7)))))
      .go();

  void markOffline() => _emit(_current.copyWith(online: false));

  /// Stops the engine: no new run starts, a run under way stops before its next page and nothing more is reported
  /// (the first download goes on in the background, ADR-M56, and may outlive the provider that made the engine).
  Future<void> dispose() {
    _disposed = true;
    return _status.close();
  }

  bool _disposed = false;

  /// Server records skipped because the phone could not store them (see [_applyPage]).
  int skippedRecords = 0;

  static const skippedKey = 'sync.skippedRecords';

  /// FR-M-163: records the pull could not store, `entity:id`, oldest first (at most 500 kept).
  Future<List<String>> skippedNow() async {
    final v = await _db.kvGet(skippedKey);
    return v == null ? <String>[] : (jsonDecode(v) as List).cast<String>();
  }

  Stream<int> watchSkippedCount() => _db.kvWatch(skippedKey).map((v) => v == null ? 0 : (jsonDecode(v) as List).length);

  Future<void> _rememberSkipped(List<String> keys) async {
    final all = {...await skippedNow(), ...keys}.toList();
    await _db.kvSet(skippedKey, jsonEncode(all.length > 500 ? all.sublist(all.length - 500) : all));
  }

  /// FR-M-163: a customer the pull skipped is read on its own (`GET /customers/{id}`, the customer page's request)
  /// and stored through the same handler; stored or gone (404) it leaves the list. Other entities stay listed (the
  /// sync centre shows the count) until a later change of theirs is stored. At most 50 a run; a failure keeps it.
  Future<void> _retrySkipped() async {
    final keys = await skippedNow();
    if (keys.isEmpty) return;
    final done = <String>{};
    final h = _handlers.pullFor('customer');
    var tried = 0;
    for (final k in keys) {
      if (_disposed || tried >= 50) break;
      final i = k.indexOf(':');
      if (i < 0 || h == null || k.substring(0, i) != 'customer') continue;
      final id = k.substring(i + 1);
      tried++;
      try {
        final d = await _api.customer(id);
        await _db.transaction(() => h.upsert(_db, id, d));
        done.add(k);
      } on ApiException catch (e) {
        if (e.statusCode == 404 || e.statusCode == 403) done.add(k);
        if (e.isOffline) break;
      } catch (e) {
        debugPrint('sync: still cannot store $k: $e');
      }
    }
    if (done.isEmpty) return;
    final left = [for (final k in await skippedNow()) if (!done.contains(k)) k];
    await _db.kvSet(skippedKey, jsonEncode(left));
  }

  /// [SyncStatus.lastErrorCode] of a run that failed on the phone itself, not on the API.
  static const clientErrorCode = 'APP_ERROR';
}

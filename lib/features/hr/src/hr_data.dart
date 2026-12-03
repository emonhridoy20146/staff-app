import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/sync/sync_handlers.dart';
import 'hr_domain.dart';

/// ERP HR data (FR-M-092, contract 1.59.0, ADR-M53). Every screen reads the ERP online (ADR-M08 exception: the
/// ERP computes every figure) and each answer is stored on the phone, so the last answer can always be read
/// offline. Nothing here is recomputed into money (CLAUDE.md §2.4).
///
/// One answer per month per screen, in `kv_settings` under `hr.<what>.<month>`; the sync change feed
/// (`hr_month`, `hr_schedule`, `payslip`, `hr_performance`) writes the same place, so an ERP change made in the
/// office reaches an open screen without a fetch.

/// Why a screen has no fresh answer.
enum HrError {
  /// No network: what is on screen is the phone's own copy.
  offline,

  /// The office has not turned the ERP HR link on (403 FEATURE_DISABLED): the screens hide themselves.
  featureOff,

  /// This account is not joined to an ERP employee (409 NOT_LINKED_TO_ERP, or `linked: false`).
  notLinked,

  /// The ERP could not be reached (503) and the server had nothing cached.
  erpUnavailable,
  failed,
}

/// Whether the ERP HR screens exist at all, as the server last answered.
enum HrAvailability { unknown, on, off }

/// The five cached answers of the feature.
enum HrWhat { month, schedule, offDays, payslips, performance }

String _name(HrWhat w) => switch (w) {
      HrWhat.month => 'month',
      HrWhat.schedule => 'schedule',
      HrWhat.offDays => 'offdays',
      HrWhat.payslips => 'payslips',
      HrWhat.performance => 'performance',
    };

String _key(HrWhat what, String month) => 'hr.${_name(what)}.$month';
String _keyName(String what, String month) => 'hr.$what.$month';
const _featureKey = 'hr.feature';

Future<void> _store(AppDatabase db, String what, String month, Json body, DateTime at) =>
    db.kvSet(_keyName(what, month), jsonEncode({'at': at.toIso8601String(), 'body': body}));

/// A stored answer and when the phone stored it.
class HrCached {
  const HrCached(this.body, this.at);
  final Json body;
  final DateTime at;
}

HrCached? _decode(String? raw) {
  if (raw == null) return null;
  try {
    final j = jsonDecode(raw);
    if (j is! Json || j['body'] is! Json) return null;
    final body = j['body'] as Json;
    if (body.isEmpty) return null;
    return HrCached(body, DateTime.tryParse((j['at'] as String?) ?? '')?.toUtc() ?? DateTime.utc(1970));
  } catch (_) {
    return null;
  }
}

/// What a 200 says about the feature: `/hr/me/attendance` and `/hr/me/schedule` do not refuse while the link is
/// off — they answer the app's own figures with `reason: hr_sync_off`, which means the same as a 403 elsewhere:
/// the office has not turned the ERP link on, so the feature hides itself (and is asked again later, see
/// [hrNeedsRecheck]). Every other reason keeps it shown with its explanation on the screen (FR-M-098 fix
/// 2026-12-03): `erp_hr_off` ("HR off in the ERP"), `not_linked`, `erp_unavailable`.
HrAvailability availabilityOf(Json body) {
  final reason = localReasonOf(body['reason'] as String?);
  return reason == HrLocalReason.hrSyncOff ? HrAvailability.off : HrAvailability.on;
}

/// The feature's last known state and when the server last said it.
class HrFeatureState {
  const HrFeatureState(this.availability, this.checkedAt);
  final HrAvailability availability;

  /// null for a value stored by an older app (no time kept): treated as long ago.
  final DateTime? checkedAt;

  static const unknown = HrFeatureState(HrAvailability.unknown, null);

  /// Reads `hr.feature`: `{"v": "on"|"off", "at": ISO}`; an older app stored the bare `"on"` / `"off"`.
  static HrFeatureState decode(String? raw) {
    if (raw == null) return unknown;
    try {
      final j = jsonDecode(raw);
      final v = j is Json ? j['v'] : j;
      final at = j is Json ? DateTime.tryParse('${j['at']}')?.toUtc() : null;
      return switch (v) {
        'on' => HrFeatureState(HrAvailability.on, at),
        'off' => HrFeatureState(HrAvailability.off, at),
        _ => unknown,
      };
    } catch (_) {
      return unknown;
    }
  }

  static String encode(HrAvailability a, DateTime at) => jsonEncode({'v': a == HrAvailability.on ? 'on' : 'off', 'at': at.toUtc().toIso8601String()});
}

/// How long an "off" answer is trusted before the phone asks the server again (owner report 2026-12-03: the
/// office turned `erp.hrSync` on, but phones that had seen it off kept the screens hidden for good).
const hrOffRecheckAfter = Duration(hours: 1);

/// Whether the phone should ask the server again: the feature is off (or never asked) and the last answer is at
/// least [hrOffRecheckAfter] old. A known "on" is never re-asked here; the screens fetch on every open anyway.
bool hrNeedsRecheck(HrFeatureState s, DateTime now) {
  if (s.availability == HrAvailability.on) return false;
  final at = s.checkedAt;
  return at == null || now.difference(at) >= hrOffRecheckAfter;
}

/// The HR change feed only carries answers while the link is on, so one arriving means the feature is on.
Future<void> _markOnFromFeed(AppDatabase db, DateTime at) async {
  if (HrFeatureState.decode(await db.kvGet(_featureKey)).availability == HrAvailability.on) return;
  await db.kvSet(_featureKey, HrFeatureState.encode(HrAvailability.on, at));
}

HrError errorOf(ApiException e) {
  if (e.statusCode == null) return HrError.offline;
  if (e.statusCode == 403 && e.problem?.code == 'FEATURE_DISABLED') return HrError.featureOff;
  if (e.statusCode == 409 && e.problem?.details?['reason'] == 'NOT_LINKED_TO_ERP') return HrError.notLinked;
  if (e.statusCode == 503) return HrError.erpUnavailable;
  return e.isNetwork ? HrError.offline : HrError.failed;
}

/// Reads of the ERP HR routes. Each one stores its answer under its month.
class HrService {
  HrService(this._ref);
  final Ref _ref;

  AppDatabase get _db => _ref.read(databaseProvider);
  FieldApi get _api => _ref.read(fieldApiProvider);

  /// Remembers whether the server has the feature on, so the Me card can hide itself offline too. Only when it
  /// changed, or (for "off") when the stored answer is due for a re-check, so its time moves on: drift wakes every
  /// `kv_settings` watcher in the app on any write there, and these screens fetch on every open.
  Future<void> _remember(HrAvailability a) async {
    final now = _ref.read(clockProvider).nowUtc();
    final stored = HrFeatureState.decode(await _db.kvGet(_featureKey));
    if (stored.availability == a && stored.checkedAt != null && (a == HrAvailability.on || !hrNeedsRecheck(stored, now))) return;
    await _db.kvSet(_featureKey, HrFeatureState.encode(a, now));
  }

  bool _rechecking = false;

  /// Asks the server again whether the feature is on, when the stored answer says off (or nothing) and is due
  /// ([hrNeedsRecheck]). One cheap read: `GET /hr/me/schedule` of this month answers 200 either way (with
  /// `reason: hr_sync_off` while the link is off) and its answer is stored for the off-day screen. Returns
  /// whether it asked. Never throws; offline it simply tries again on the next trigger.
  Future<bool> recheckIfDue() async {
    if (_rechecking) return false;
    final now = _ref.read(clockProvider).nowUtc();
    if (!hrNeedsRecheck(HrFeatureState.decode(await _db.kvGet(_featureKey)), now)) return false;
    _rechecking = true;
    try {
      await refresh(HrWhat.schedule, _ref.read(clockProvider).businessDate().substring(0, 7));
      return true;
    } finally {
      _rechecking = false;
    }
  }

  Future<Json> _fetch(HrWhat what, String month) => switch (what) {
        HrWhat.month => _api.hrMyAttendance(month),
        HrWhat.schedule => _api.hrMySchedule(month),
        HrWhat.offDays => _api.hrMyOffDayPlans(month),
        HrWhat.payslips => _api.myPayslips(month),
        HrWhat.performance => _api.hrMyPerformance(month),
      };

  /// Fetches one answer and stores it. Returns null when it worked, else why it did not; the stored answer (if
  /// any) stays, so the screen keeps showing it. Never throws.
  Future<HrError?> refresh(HrWhat what, String month) async {
    try {
      final body = await _fetch(what, month);
      await _store(_db, _name(what), month, body, _ref.read(clockProvider).nowUtc());
      await _remember(availabilityOf(body));
      return null;
    } on ApiException catch (e) {
      final err = errorOf(e);
      if (err == HrError.featureOff) await _remember(HrAvailability.off);
      return err;
    } catch (_) {
      return HrError.failed;
    }
  }

  /// I choose to work (or stay off) on one off day (FR-HR-003). Online only: the contract has no sync mutation
  /// for it, so nothing is queued and the user is asked to try again with network (ADR-M53). Returns the saved
  /// plan, or why it was refused (`rule` is `OFF_DAY_PLAN_WINDOW` / `ERP_REJECTED` on a 422).
  Future<(HrOffDayPlan?, HrError?, String?)> setOffDayPlan({required String date, required bool work}) async {
    try {
      final j = await _api.hrSetMyOffDayPlan(date: date, plan: work ? 'work' : 'off');
      await _patchCachedPlan(date, j);
      return (HrOffDayPlan.fromJson(j), null, null);
    } on ApiException catch (e) {
      final err = errorOf(e);
      if (err == HrError.featureOff) await _remember(HrAvailability.off);
      final rule = e.statusCode == 422 ? (e.problem?.details?['rule'] as String?) : null;
      return (null, err, rule);
    }
  }

  /// Keeps the month's stored list in step with a plan just set, so the screen is right offline as well.
  Future<void> _patchCachedPlan(String date, Json plan) async {
    final month = date.substring(0, 7);
    final cached = _decode(await _db.kvGet(_key(HrWhat.offDays, month)));
    if (cached == null) return;
    final items = <Json>[
      for (final p in (cached.body['items'] as List?) ?? const [])
        if (p is Json && p['date'] != date) p,
      plan,
    ]..sort((a, b) => ((a['date'] as String?) ?? '').compareTo((b['date'] as String?) ?? ''));
    await _store(_db, _name(HrWhat.offDays), month, {...cached.body, 'items': items}, cached.at);
  }
}

final hrServiceProvider = Provider<HrService>(HrService.new);

/// Whether the HR screens are shown: hidden once the server has said FEATURE_DISABLED, back as soon as it
/// answers again.
final hrFeatureStateProvider = StreamProvider<HrFeatureState>(
  (ref) => ref.watch(databaseProvider).kvWatch(_featureKey).map(HrFeatureState.decode),
);

final hrAvailabilityProvider = Provider<AsyncValue<HrAvailability>>(
  (ref) => ref.watch(hrFeatureStateProvider).whenData((s) => s.availability),
);

/// Keeps the stored answer from going stale (owner report 2026-12-03): while it says off (or nothing), the phone
/// asks the server again at start and after every successful sync, at most once per [hrOffRecheckAfter]. Watched
/// by [hrShownProvider] and [hrKnownOnProvider], so it runs while Home, Me or Settings is on screen even when
/// every HR entry is hidden.
final hrRecheckProvider = Provider<void>((ref) {
  final svc = ref.watch(hrServiceProvider);
  Future<void> kick() async {
    try {
      await svc.recheckIfDue();
    } catch (_) {
      // Never break a screen over a background check.
    }
  }

  ref.listen(syncStatusProvider, (prev, next) {
    // The status's first value is the engine's current one (not a sync that just finished); start-up is the
    // microtask below.
    if (prev == null || !prev.hasValue) return;
    final at = next.value?.lastSuccessAt;
    if (at != null && at != prev.value?.lastSuccessAt) kick();
  });
  Future<void>.microtask(kick);
});

/// Shown in Me and in Settings unless the server has said the feature is off (unknown = shown: the first open
/// of a screen is what asks the server). An "off" is asked again by [hrRecheckProvider], so turning the link on
/// in the office brings the screens back within an hour, or at once with the next HR change on the sync feed.
final hrShownProvider = Provider<bool>((ref) {
  ref.watch(hrRecheckProvider);
  return ref.watch(hrAvailabilityProvider).value != HrAvailability.off;
});

/// Home only asks about an off day once the phone knows the feature really is on, so a staff member whose
/// office does not use ERP HR never pays for two requests on every Home open (the re-check costs one, at most
/// hourly, and only while the stored answer is not "on").
final hrKnownOnProvider = Provider<bool>((ref) {
  ref.watch(hrRecheckProvider);
  return ref.watch(hrAvailabilityProvider).value == HrAvailability.on;
});

/// The argument of the cache / fetch families: one screen's one month.
typedef HrAsk = ({HrWhat what, String month});

/// The stored answer of one month, watched so a sync change reaches an open screen.
final hrCacheProvider = StreamProvider.autoDispose.family<HrCached?, HrAsk>(
  (ref, ask) => ref.watch(databaseProvider).kvWatch(_key(ask.what, ask.month)).map(_decode),
);

/// The fetch of one month: null when it worked, else the reason. A screen watches it to start it; a
/// pull-to-refresh runs `ref.refresh`. Never throws.
final hrRefreshProvider = FutureProvider.autoDispose.family<HrError?, HrAsk>(
  (ref, ask) => ref.read(hrServiceProvider).refresh(ask.what, ask.month),
);

/// What a screen draws: the parsed answer (fresh or stored), when the phone stored it, and what went wrong.
class HrView<T> {
  const HrView({this.data, this.savedAt, this.error, this.loading = false});
  final T? data;

  /// When the phone stored this answer (shown as "saved at" while offline).
  final DateTime? savedAt;

  /// The last fetch's problem; with [data] it means "this is the stored copy".
  final HrError? error;

  /// A first fetch is still running and the phone has nothing stored.
  final bool loading;

  bool get isEmpty => data == null;

  /// The answer on screen is the phone's copy, not a fresh one.
  bool get fromCache => data != null && error != null;
}

/// Joins the stored answer and the fetch of one month into what a screen shows.
HrView<T> _view<T>(Ref ref, HrAsk ask, T Function(Json) parse) {
  final cache = ref.watch(hrCacheProvider(ask));
  final refresh = ref.watch(hrRefreshProvider(ask));
  final cached = cache.value;
  final error = refresh.value;
  T? data;
  if (cached != null) {
    try {
      data = parse(cached.body);
    } catch (_) {
      data = null; // a stored answer from an older app that cannot be read: treated as nothing stored
    }
  }
  return HrView<T>(
    data: data,
    savedAt: cached?.at,
    error: error,
    loading: data == null && (refresh.isLoading || cache.isLoading),
  );
}

/// My ERP attendance month (screen 1).
final hrMonthViewProvider = Provider.autoDispose.family<HrView<HrMonth>, String>(
  (ref, month) => _view(ref, (what: HrWhat.month, month: month), HrMonth.fromJson),
);

/// My shift, weekly offs and holidays (screen 2).
final hrScheduleViewProvider = Provider.autoDispose.family<HrView<HrSchedule>, String>(
  (ref, month) => _view(ref, (what: HrWhat.schedule, month: month), HrSchedule.fromJson),
);

/// My off-day plans of a month (screen 2).
final hrOffDayPlansViewProvider = Provider.autoDispose.family<HrView<List<HrOffDayPlan>>, String>(
  (ref, month) => _view(
    ref,
    (what: HrWhat.offDays, month: month),
    (j) => [for (final p in (j['items'] as List?) ?? const []) if (p is Json) HrOffDayPlan.fromJson(p)],
  ),
);

/// My payslip and advances of a month (screens 3 and 4).
final hrPayslipsViewProvider = Provider.autoDispose.family<HrView<PayslipMonth>, String>(
  (ref, month) => _view(ref, (what: HrWhat.payslips, month: month), PayslipMonth.fromJson),
);

/// My ERP target and achievement (screen 5).
final hrPerformanceViewProvider = Provider.autoDispose.family<HrView<HrPerformance>, String>(
  (ref, month) => _view(ref, (what: HrWhat.performance, month: month), HrPerformance.fromJson),
);

/// A sync change of one of my HR answers (contract 1.59.0 change feed, FR-HR-006): the payload is the GET
/// answer, so it is stored as that month's copy and an open screen shows it at once. `id` is
/// `<userId>:<YYYY-MM>` (`hr_schedule`: the user id, with the month in the payload).
class HrPullHandler implements PullHandler {
  HrPullHandler(this.entity, this._what);

  @override
  final String entity;
  final String _what;

  /// The month an id or payload is about; null = cannot tell, and then nothing is stored.
  static String? monthOf(String id, Json data) {
    final m = data['month'];
    if (m is String && m.length >= 7) return m.substring(0, 7);
    final i = id.lastIndexOf(':');
    final tail = i < 0 ? '' : id.substring(i + 1);
    return RegExp(r'^\d{4}-\d{2}$').hasMatch(tail) ? tail : null;
  }

  @override
  Future<void> upsert(AppDatabase db, String id, Json data) async {
    final month = monthOf(id, data);
    if (month == null) return;
    // A pull handler runs inside the sync transaction and has no clock; the device time is good enough for the
    // "saved at" line and the screen's own fetch replaces it with the server's answer.
    final now = DateTime.now().toUtc();
    await _store(db, _what, month, data, now);
    await _markOnFromFeed(db, now);
  }

  /// The server dropping an answer (a payslip taken back) empties the stored copy; the screen then shows
  /// nothing rather than a stale payslip.
  @override
  Future<void> delete(AppDatabase db, String id, {String? reason}) async {
    final month = monthOf(id, const {});
    if (month == null) return;
    await _store(db, _what, month, const {}, DateTime.now().toUtc());
  }
}

List<PullHandler> hrPullHandlers() => [
      HrPullHandler('hr_month', 'month'),
      HrPullHandler('hr_schedule', 'schedule'),
      HrPullHandler('payslip', 'payslips'),
      HrPullHandler('hr_performance', 'performance'),
    ];

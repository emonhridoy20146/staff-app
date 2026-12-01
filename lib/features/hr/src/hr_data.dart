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
/// off — they answer the app's own figures with `reason: hr_sync_off` (or `erp_hr_off`), which means the same as
/// a 403 elsewhere: there is nothing from the ERP to show, so the feature hides itself. The ERP merely being
/// unreachable, or this account not being joined to an employee, leaves the feature where it was.
HrAvailability availabilityOf(Json body) {
  final reason = localReasonOf(body['reason'] as String?);
  final off = reason == HrLocalReason.hrSyncOff || reason == HrLocalReason.erpHrOff;
  return off ? HrAvailability.off : HrAvailability.on;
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
  /// changed: drift wakes every `kv_settings` watcher in the app on any write there, and these screens fetch
  /// on every open.
  Future<void> _remember(HrAvailability a) async {
    final value = jsonEncode(a == HrAvailability.on ? 'on' : 'off');
    if (await _db.kvGet(_featureKey) == value) return;
    await _db.kvSet(_featureKey, value);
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
final hrAvailabilityProvider = StreamProvider<HrAvailability>(
  (ref) => ref.watch(databaseProvider).kvWatch(_featureKey).map((raw) {
    if (raw == null) return HrAvailability.unknown;
    try {
      return jsonDecode(raw) == 'on' ? HrAvailability.on : HrAvailability.off;
    } catch (_) {
      return HrAvailability.unknown;
    }
  }),
);

/// Shown in Me and in Settings unless the server has said the feature is off (unknown = shown: the first open
/// of a screen is what asks the server).
final hrShownProvider = Provider<bool>((ref) => ref.watch(hrAvailabilityProvider).value != HrAvailability.off);

/// Home only asks about an off day once the phone knows the feature really is on, so a staff member whose
/// office does not use ERP HR never pays for two requests on every Home open.
final hrKnownOnProvider = Provider<bool>((ref) => ref.watch(hrAvailabilityProvider).value == HrAvailability.on);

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
    await _store(db, _what, month, data, DateTime.now().toUtc());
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

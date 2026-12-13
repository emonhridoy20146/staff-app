import 'dart:convert';
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/location/location_gate.dart';
import '../core/map/map_config_provider.dart';
import '../core/media/media.dart';
import '../core/notifications/push_router.dart';
import '../core/notifications/push_service.dart';
import '../core/providers.dart';
import '../core/settings/ui_prefs.dart';
import '../core/sync/sync_engine.dart';
import '../core/theme/app_theme.dart';
import '../core/notifications/reminders.dart' show reminderSchedulerProvider;
import '../features/promises/promises.dart' show cancelRefusedPromiseReminders;
import '../features/customers/customers.dart' show finishLeavingCustomers;
import '../features/visits/visits.dart' show resendVisitPhotoLinks;
import '../features/attendance/attendance.dart';
import '../features/auth/auth.dart';
import '../features/collections/collections.dart';
import '../features/location/location.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'shell.dart';

/// How often to sync on its own while the app is open and signed in. Owner 2026-11-23: customer pages must not
/// reload every few minutes; once every 15 minutes is fine, and only when online. Saved work still goes out at
/// once (each use case kicks a sync), and network-back / app-resume / pull-down still sync immediately.
const foregroundSyncEvery = Duration(minutes: 15);

class FieldApp extends ConsumerStatefulWidget {
  const FieldApp({super.key, this.watchConnectivity = true});

  /// Off in widget tests (no platform channel).
  final bool watchConnectivity;

  @override
  ConsumerState<FieldApp> createState() => _FieldAppState();
}

class _FieldAppState extends ConsumerState<FieldApp> with WidgetsBindingObserver {
  DateTime? _pausedAt;
  Timer? _timer;
  Timer? _dayTimer;
  StreamSubscription<List<ConnectivityResult>>? _net;
  StreamSubscription<SyncStatus>? _status;
  StreamSubscription<String>? _opens;

  /// FR-M-093: a tapped notification's route that waits for sign-in (app lock, PIN).
  String? _pendingOpen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(foregroundSyncEvery, (_) => unawaited(_timerKick()));
    // FR-M-113: a new Dhaka day is noticed within 30 s while the app is open (see [_checkDay]).
    _dayTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkDay());
    if (widget.watchConnectivity) {
      _net = Connectivity().onConnectivityChanged.listen(_onNetwork);
      unawaited(Connectivity().checkConnectivity().then(_onNetwork).catchError((Object _) {}));
    }
    // After each sync that reached the server: upload photos. Photos are independent of data sync (FR-M-069):
    // a sync that ended with a server error (one bad pull, a 5xx) must not hold them back, so only "offline"
    // skips them. Before 2026-11-23 they waited for a fully successful sync.
    // App open (FR-M-089): once signed in, photos left from an earlier run are linked and uploaded at once.
    ref.listenManual(sessionProvider.select((s) => s.stage), (prev, stage) {
      if (stage == SessionStage.ready && prev != SessionStage.ready) {
        _recoverMedia();
        // FR-M-091: register this phone's push token and listen for pushes while signed in.
        unawaited(ref.read(pushServiceProvider).start().catchError((Object _) {}));
        // FR-M-142: the map service the owner chose (the saved one stays when this fails).
        unawaited(ref.read(serverMapConfigProvider.notifier).refresh(force: true));
        final pending = _pendingOpen;
        _pendingOpen = null;
        if (pending != null) _openRoute(pending);
      }
    }, fireImmediately: true);
    // FR-M-093: a tapped notification opens its screen (once signed in).
    _opens = ref.read(pushOpenRequestsProvider).stream.listen(_openRoute);
    _status = ref.read(syncEngineProvider).status.listen((s) {
      // A sync may have corrected the clock (server time), and with it the date.
      if (!s.running) _checkDay(sync: false);
      // FR-M-125: a promise the server refused does not remind anybody.
      if (!s.running) {
        final lang = ref.read(languageCodeProvider);
        final l = lookupAppLocalizations(Locale(lang));
        final f = ref.read(fmtProvider);
        unawaited(cancelRefusedPromiseReminders(
          ref.read(databaseProvider),
          ref.read(reminderSchedulerProvider),
          // FR-M-127: the reopened promise's reminder, worded as when it was saved.
          reminderText: (p, c) => (
            title: l.reminderTitle(c == null ? '' : (lang == 'en' ? (c.nameEn ?? c.nameBn) : c.nameBn)),
            body: l.reminderBody(f.money(p.promisedAmountPoisha)),
          ),
        ).catchError((Object _) => 0));
      }
      if (s.running || !s.online) return;
      unawaited(ref.read(mediaServiceProvider).uploadPending().catchError((Object _) {}));
      if (s.lastErrorCode != null || s.lastSuccessAt == null) return;
      _purgeOncePerDay();
      // FR-M-124: customers that left my scope while I had unsent work about them go once that work is sent.
      unawaited(finishLeavingCustomers(ref.read(databaseProvider)).catchError((Object _) => 0));
      // FR-M-061: after a reinstall, today's work-in comes back from the server instead of being asked again.
      unawaited(ref.read(attendanceServiceProvider).restoreTodayIfMissing().catchError((Object _) => 0));
      // FR-M-142: a changed map service arrives with a sync (asked at most hourly).
      unawaited(ref.read(serverMapConfigProvider.notifier).refresh());
    });
  }

  /// Network back → sync now (the dot turns green once the server answers); no network → grey dot at once.
  void _onNetwork(List<ConnectivityResult> r) {
    if (r.any((x) => x != ConnectivityResult.none)) {
      // FR-M-103: back online → queued work goes at once, past its backoff (`failed` items stay as they are).
      _syncNowOnline();
      unawaited(ref.read(pushServiceProvider).retry().catchError((Object _) {}));
      // Photos that failed only for want of a network go now, not after their backoff (FR-M-089).
      if (ref.read(sessionProvider).stage == SessionStage.ready) {
        unawaited(ref.read(mediaServiceProvider).onNetworkBack().catchError((Object _) {}));
      }
    } else {
      ref.read(syncEngineProvider).markOffline();
    }
  }

  /// The 15-minute sync runs only when the phone has a network; offline it would only fail.
  Future<void> _timerKick() async {
    if (widget.watchConnectivity) {
      try {
        final r = await Connectivity().checkConnectivity();
        if (!r.any((x) => x != ConnectivityResult.none)) return;
      } catch (_) {}
    }
    if (mounted) _kick('timer');
  }

  void _openRoute(String route) {
    if (ref.read(sessionProvider).stage != SessionStage.ready) {
      _pendingOpen = route;
      return;
    }
    unawaited(ref.read(routerProvider).push<void>(route));
  }

  /// FR-M-113: moves "today" on when the Dhaka date changed (app open overnight, back from the background, the
  /// server corrected the clock). A new day also asks the server once: due lists, the target and attendance
  /// are per day. [sync] is false when a sync has just ended.
  void _checkDay({bool sync = true}) {
    if (!mounted) return;
    if (ref.read(businessDateProvider.notifier).check() && sync) _kick('new-day');
  }

  /// FR-M-119 (docs/06 §2): once a day after a good sync, outbox rows sent more than 7 days ago and the files of
  /// photos confirmed on the server more than 7 days ago are removed. They were never removed: storage only grew
  /// on phones with little of it. Nothing unsent is touched (pending, failed, held and discarded rows stay).
  void _purgeOncePerDay() {
    final db = ref.read(databaseProvider);
    final today = ref.read(businessDateProvider);
    unawaited(() async {
      if (await db.kvGet(_purgedKey) == jsonEncode(today)) return;
      await db.kvSet(_purgedKey, jsonEncode(today));
      await ref.read(syncEngineProvider).purgeDone();
      await ref.read(mediaServiceProvider).purgeOld();
    }().catchError((Object _) {}));
  }

  static const _purgedKey = 'maintenance.purgedOn';

  void _recoverMedia() {
    unawaited(ref.read(mediaServiceProvider).recover().catchError((Object _) {}));
    // FR-M-112: visit photo links an older build could not send go now (contract 1.83.0).
    unawaited(resendVisitPhotoLinks(ref.read(outboxWriterProvider), ref.read(databaseProvider)).then((n) {
      if (n > 0) _kick('visit-photos');
    }).catchError((Object _) {}));
  }

  void _syncNowOnline() {
    if (ref.read(sessionProvider).stage != SessionStage.ready) return;
    unawaited(ref.read(syncEngineProvider).syncNow().catchError((Object _) {}));
  }

  void _kick(String reason) {
    if (ref.read(sessionProvider).stage != SessionStage.ready) return;
    unawaited(ref.read(syncEngineProvider).kick(reason: reason));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final clock = ref.read(clockProvider);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pausedAt ??= clock.nowUtc();
    } else if (state == AppLifecycleState.resumed) {
      final away = _pausedAt == null ? Duration.zero : clock.nowUtc().difference(_pausedAt!);
      _pausedAt = null;
      _checkDay(sync: false);
      if (away >= appLockAfter) ref.read(sessionProvider.notifier).lock();
      // Coming back from the camera or a call must not reload the page: sync on resume only when the last good
      // sync is older than [foregroundSyncEvery] or the last one failed (owner 2026-11-23).
      final s = ref.read(syncEngineProvider).current;
      final last = s.lastSuccessAt;
      if (last == null || s.lastErrorCode != null || clock.nowUtc().difference(last) >= foregroundSyncEvery) _kick('resume');
      // FR-M-077: renew the native service's tracking token when it runs out within 12 h (or was refused).
      if (ref.read(sessionProvider).stage == SessionStage.ready) {
        unawaited(ref.read(locationTrackerProvider).onAppResumed());
        // Back in front: photos whose backoff is over go now, without waiting for a sync (FR-M-089).
        _recoverMedia();
        unawaited(ref.read(pushServiceProvider).retry().catchError((Object _) {}));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _dayTimer?.cancel();
    unawaited(_net?.cancel());
    unawaited(_status?.cancel());
    unawaited(_opens?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(uiPrefsProvider);
    final router = ref.watch(routerProvider);
    ref.watch(collectionsBackgroundProvider);
    ref.watch(locationBackgroundProvider);
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: Locale(prefs.language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      theme: AppTheme.light(highContrast: prefs.highContrast),
      darkTheme: AppTheme.dark(highContrast: prefs.highContrast),
      themeMode: prefs.themeMode,
      builder: (context, child) {
        Widget inner = child ?? const SizedBox.shrink();
        // Location gate: block the app when location permission or GPS is off
        // (only once the user is fully signed in and past onboarding, and only while on duty: owner 2026-11-30).
        final stage = ref.watch(sessionProvider.select((s) => s.stage));
        if (stage == SessionStage.ready) {
          // Only the on-duty bool: the root must not rebuild on every attendance change.
          final onDuty = ref.watch(todayAttendanceProvider.select((a) => a.value?.status == DayStatus.onDuty || a.value?.status == DayStatus.onBreak));
          inner = LocationGateScreen(onDuty: onDuty, child: inner);
        }
        return DemoRibbon(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)),
            child: inner,
          ),
        );
      },
    );
  }
}

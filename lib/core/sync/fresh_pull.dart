import '../api/api_models.dart';

/// What a pull-to-refresh with `fresh=true` brought (FR-M-088, contract 1.56.0 `erpSync`).
enum FreshPullKind {
  /// The server synced from the ERP just now (or joined a run that did).
  updated,

  /// The ERP sync stopped for time; the rest comes with the next sync.
  partial,

  /// The last ERP sync is so recent the server did not run another (`skipped: recent`).
  recent,

  /// Another server is syncing from the ERP right now (`skipped: busy`).
  busy,

  /// The ERP did not answer (`skipped: erp_unavailable`); the normal pull still came.
  erpUnavailable,

  /// The pull worked but the server said nothing about the ERP (older server, or the phone took a snapshot).
  synced,

  /// No internet: nothing was sent, the phone's data stays as it is.
  offline,

  /// The sync failed for another reason; [FreshPullResult.code] says which.
  failed,
}

class FreshPullResult {
  const FreshPullResult(this.kind, {this.lastSyncAt, this.code});
  final FreshPullKind kind;

  /// When the server last finished an ERP sync (null when unknown).
  final DateTime? lastSyncAt;
  final String? code;
}

/// Reads one pull-to-refresh run: the sync's end state first (offline, failed), then the server's `erpSync`.
FreshPullResult classifyFreshPull({required ErpSyncOutcome? erp, required bool online, String? errorCode}) {
  if (!online) return FreshPullResult(FreshPullKind.offline, lastSyncAt: erp?.lastSyncAt);
  if (errorCode != null) return FreshPullResult(FreshPullKind.failed, lastSyncAt: erp?.lastSyncAt, code: errorCode);
  if (erp == null) return const FreshPullResult(FreshPullKind.synced);
  final kind = erp.ran
      ? (erp.partial ? FreshPullKind.partial : FreshPullKind.updated)
      : switch (erp.skipped) {
          'recent' => FreshPullKind.recent,
          'busy' => FreshPullKind.busy,
          'erp_unavailable' => FreshPullKind.erpUnavailable,
          _ => FreshPullKind.synced,
        };
  return FreshPullResult(kind, lastSyncAt: erp.lastSyncAt);
}

/// How old ERP data is, in the unit people say it in (FR-M-088): under a minute is "just now".
sealed class ErpAge {
  const ErpAge();

  factory ErpAge.between(DateTime at, DateTime now) {
    final d = now.difference(at);
    if (d.inSeconds < 60) return const ErpAgeJustNow();
    if (d.inMinutes < 60) return ErpAgeMinutes(d.inMinutes);
    if (d.inHours < 24) return ErpAgeHours(d.inHours);
    return ErpAgeDays(d.inDays);
  }
}

class ErpAgeJustNow extends ErpAge {
  const ErpAgeJustNow();
}

class ErpAgeMinutes extends ErpAge {
  const ErpAgeMinutes(this.n);
  final int n;
}

class ErpAgeHours extends ErpAge {
  const ErpAgeHours(this.n);
  final int n;
}

class ErpAgeDays extends ErpAge {
  const ErpAgeDays(this.n);
  final int n;
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../time/clock.dart';

/// Data-only push messages that ask the phone to sync (FR-M-088, contract 1.56.0 §3.9q).
///
/// After the ERP tells field-api that a customer changed, field-api sends the phones holding that customer a
/// data-only FCM message `{ "type": "sync", "reason": "erp", "customerId": "…" }` (collapse key `sync`, no title or
/// body). The app answers with a normal `GET /sync/pull` (never `fresh=true`) and shows nothing: no notification,
/// no sound, no snack.
///
/// A burst of ERP edits must not become a burst of pulls: at most one sync starts per [minGap] (15 s). A message
/// inside the gap is folded into one trailing sync at the end of the gap; more messages in the same gap add
/// nothing. The sync engine itself also coalesces a request made while a run is going.
class PushSyncTrigger {
  PushSyncTrigger({required Clock clock, required Future<void> Function() sync, this.minGap = const Duration(seconds: 15)})
      : _clock = clock,
        _sync = sync;

  final Clock _clock;
  final Future<void> Function() _sync;
  final Duration minGap;

  DateTime? _lastStart;
  Timer? _trailing;

  /// True for a message this class owns (`type: sync`); the caller then shows nothing for it.
  static bool isSyncMessage(Map<String, dynamic> data) => data['type'] == 'sync';

  /// Handles one push message's data. Returns false for any other message type (left to its own handler).
  bool handle(Map<String, dynamic> data) {
    if (!isSyncMessage(data)) return false;
    if (_trailing != null) return true; // already folded into the coming sync
    final now = _clock.nowUtc();
    final last = _lastStart;
    final wait = last == null ? Duration.zero : minGap - now.difference(last);
    if (wait <= Duration.zero) {
      _start();
    } else {
      _trailing = Timer(wait, () {
        _trailing = null;
        _start();
      });
    }
    return true;
  }

  void _start() {
    _lastStart = _clock.nowUtc();
    // A failed or offline pull is the sync engine's business (backoff, status chip); nothing to show here.
    unawaited(_sync().catchError((Object _) {}));
  }

  void dispose() {
    _trailing?.cancel();
    _trailing = null;
  }
}

/// One trigger for the app; the push transport (FCM, owner decision D-1) hands every data message to it.
final pushSyncTriggerProvider = Provider<PushSyncTrigger>((ref) {
  final t = PushSyncTrigger(clock: ref.watch(clockProvider), sync: () => ref.read(syncEngineProvider).kick(reason: 'push'));
  ref.onDispose(t.dispose);
  return t;
});

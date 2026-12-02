import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../feature/feature_manifest.dart';
import 'push_sync.dart';

/// The one entry for push messages (FR-M-088, FR-M-090). The push transport (FCM, owner decision D-1, not added
/// yet) calls [route] with each message's data; `type: sync` goes to [PushSyncTrigger], every other type to the
/// feature that declares it ([PushMessageDef]). Unknown types are ignored (answer false).
class PushRouter {
  PushRouter(this._ref);
  final Ref _ref;

  bool route(Map<String, dynamic> data) {
    if (_ref.read(pushSyncTriggerProvider).handle(data)) return true;
    for (final m in _ref.read(featureManifestsProvider)) {
      for (final h in m.pushMessages) {
        if (h.handle(_ref, data)) return true;
      }
    }
    return false;
  }

  /// FR-M-093: the route a tap on this message opens, from the feature that declares one; null when none does.
  String? openRouteFor(Map<String, dynamic> data) {
    for (final m in _ref.read(featureManifestsProvider)) {
      for (final h in m.pushMessages) {
        final r = h.openRoute?.call(data);
        if (r != null) return r;
      }
    }
    return null;
  }
}

/// Routes the user asked to open by tapping a notification (FR-M-093); the app navigates once signed in.
final pushOpenRequestsProvider = Provider<StreamController<String>>((ref) {
  final c = StreamController<String>.broadcast();
  ref.onDispose(() => unawaited(c.close()));
  return c;
});

final pushRouterProvider = Provider<PushRouter>(PushRouter.new);

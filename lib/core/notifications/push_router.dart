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
}

final pushRouterProvider = Provider<PushRouter>(PushRouter.new);

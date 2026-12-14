# 04 — Architecture (staff-app)

## 1. Stack
| Concern | Choice |
|---|---|
| Framework | Flutter (stable, Dart 3), Android first |
| State & DI | Riverpod 2 (code-gen `riverpod_generator`) |
| Navigation | go_router (typed routes) |
| Local DB | drift (SQLite) + `sqlcipher_flutter_libs` (encryption) |
| HTTP | dio + interceptors (auth, version gate, gzip, retry), generated client or freezed models (ADR-M04) |
| Models | freezed + json_serializable |
| Background work | workmanager (periodic sync), foreground service for tracking (via location engine) |
| Location | `LocationEngine` interface → `flutter_background_geolocation` impl (if licensed) or `geolocator` + foreground service + `flutter_activity_recognition` impl (ADR-009) |
| Maps | flutter_map 8.3 through one `core/map/AppMap` (FR-M-142, ADR-M65): the map service from `GET /maps/config` (saved, OSM fallback), flutter_map's built-in tile cache (200 MB, 30 days), grid clustering in Dart |
| Camera | camera (custom capture UI), image (compress/watermark in isolate) |
| Push | firebase_messaging + flutter_local_notifications |
| Secure storage | flutter_secure_storage (Keystore) |
| Biometric | local_auth |
| Device info / integrity | device_info_plus, package_info_plus, `safe_device`-style root/dev-mode checks; Play Integrity (if Play distributed, P4) |
| Connectivity | connectivity_plus + real reachability ping |
| Time | timezone (Asia/Dhaka), server offset |
| IDs | uuid (v7) |
| i18n | flutter_localizations + intl ARB |
| Logging/crash | `logger` + Sentry or Firebase Crashlytics (OD-M03) with PII scrubbing |
| Tests | flutter_test, mocktail, drift in-memory, integration_test + Patrol for E2E |
| Lint | flutter_lints (strict) + `custom_lint` rule package `fos_lints` enforcing feature boundaries |

## 2. Layering
```
presentation (widgets, screens, controllers: Riverpod Notifiers)
   → application (use cases: RecordCollection, CheckInVisit, StartBreak …)
      → domain (entities, value objects, pure rules: priority, cashOnHand, receiptNo)
      → data (repositories: local drift DAOs + remote API + sync queue)
```
Rule: **UI never calls the network directly.** Writes go: use case → local DB transaction (entity + outbox mutation) → sync engine uploads later. Reads come from local DB streams.

## 3. Features (modules)
Each feature: `lib/features/<name>/` with `manifest.dart`, public `<name>.dart` barrel, and private `src/`.

```dart
// lib/core/feature/feature_manifest.dart
class FeatureManifest {
  final String name;
  final String? flag;                    // e.g. 'module.collections' (default OFF until server says ON)
  final List<String> permissions;        // keys checked by this feature (must exist in master catalog)
  final List<RouteBase> routes;
  final List<NavDestinationDef> nav;     // bottom-nav or Me-menu entries
  final List<SyncEntityHandler> syncHandlers; // pull upsert/delete + push mutation types it owns
  final List<DriftMigrationStep> migrations;
  final List<CustomerActionDef> customerActions; // extension point: buttons on customer detail
  final List<TodayCardDef> todayCards;            // extension point: cards on Today (`alert: true` = above the shortcuts)
  final List<WorkLogSourceDef> workLogSources;    // extension point: the user's own work of a day (Today's Work); optional handledCustomers (Home's "হয়ে গেছে", FR-M-145)
  final List<AlertSourceDef> alertSources;        // extension point: what waits for the user (the bell, FR-M-044)
  final List<QuickActionDef> quickActions;        // extension point: shortcuts in Home's grid (FR-M-083)
  final List<SettingsRowDef> settingsRows;        // extension point: rows in Settings, by section (FR-M-084)
}
```

| Feature | Flag | Permissions | Owns local tables | Push mutation types |
|---|---|---|---|---|
| `auth` | — | — | (secure storage) | — |
| `onboarding` | — | — | `consents` | — |
| `shell` | — | — | — | — |
| `today` | — | — | — | — |
| `customers` | `module.customers` | `customer.view`, `customer.location.propose` | `customers`, `plans`, `schedule_lines`, `erp_payments`, `location_proposals` | `location_proposal` |
| `tags` | `module.tags` | `tag.view`, `tag.set` | `tag_events` | `tag` |
| `collections` | `module.collections` | `collection.record`, `collection.view` | `collections`, `receipt_blocks` | `collection` |
| `cash` | `module.cash` | `cash.view`, `cash.deposit.record` | `deposits`, `cash_closings`, `cash_position` | `deposit`, `cash_closing` |
| `visits` | `module.visits` | `visit.record`, `visit.view` | `visits` | `visit`, `visit_checkout`, `visit_photo` |
| `notes` | `module.notes` | `note.create`, `note.view` | `notes` | `note` |
| `promises` | `module.promises` | `promise.create`, `promise.view` | `promises` | `promise`, `promise_cancel` |
| `media` | — | — | `media_queue` | (HTTP upload) |
| `attendance` | `module.attendance` | `attendance.record`, `leave.request` | `attendance_events`, `attendance_day` | `attendance_event` |
| `handovers` | `module.handovers` | — (receiver), `handover.request` | `handovers` | `handover_decision` |
| `location` | `module.location` | — (staff on duty) | `location_queue`, `heartbeat_state` | (batch HTTP) |
| `map` | `module.customers` | `customer.view` | tile cache (flutter_map `BuiltInMapCachingProvider`, app cache folder `fm_cache`) | Settings row "Offline map" |
| `notifications` | `module.notifications` | — | `notifications` | — |
| `sync` | `module.sync` | — | `outbox`, `sync_state`, `id_map` | — |
| `settings` | — | — | `kv_settings` | — |
| `performance` | `module.reports` | — | — | — |
| `microfinance` | `module.microfinance` | reserved | none — README only | — |

Future features land in `lib/features/<new-feature>/` and register in `lib/app/features.dart` (the only list).

## 4. Folder tree
```
staff-app/
├── CLAUDE.md · README.md · pubspec.yaml · analysis_options.yaml · l10n.yaml · Makefile
├── .env.example                      # names only (used by --dart-define-from-file)
├── config/live.env                   # committed, public values only: live test server (ADR-M16)
├── .run/                             # Android Studio run configurations: Live API, Live API (release), Demo
├── android/                          # app id, flavors (dev, staging, prod), foreground service config, network security config
├── assets/ fonts/ (Inter, NotoSansBengali, HindSiliguri, JetBrainsMono) · images/ · lottie/ (success, optional)
├── docs/ 01…09 · CHANGELOG.md · design-tokens.json
├── packages/
│   ├── field_api_client/             # generated from field-api openapi.yaml (do not edit)
│   └── fos_lints/                    # custom_lint rules: feature boundary, no network in UI, no DateTime.now() in domain
├── tool/ gen_api.sh · check_permissions.dart · check_l10n.dart
├── integration_test/ journeys/*.dart (Patrol)
├── test/ (mirrors lib/)
└── lib/
    ├── main_dev.dart · main_staging.dart · main_prod.dart
    ├── app/ app.dart · router.dart · features.dart (ONLY feature list) · bootstrap.dart
    ├── core/
    │   ├── config/ env, flavors
    │   ├── db/ app_database.dart (drift), encryption, migrations registry
    │   ├── network/ dio_client.dart, interceptors (auth refresh single-flight, 426 gate, gzip, request id), reachability
    │   ├── sync/ sync_engine.dart, outbox, pull_handler_registry, push_dispatcher, backoff, id_map
    │   ├── auth/ session, pin_lock, biometric
    │   ├── permissions/ permission_service (effective keys from server), Can widget
    │   ├── flags/ flag_service
    │   ├── location/ location_engine.dart (interface), impls/, duty_guard.dart, filters.dart
    │   ├── media/ camera_capture, compress_watermark (isolate), upload_queue
    │   ├── notifications/ fcm, local_notifications, channels
    │   ├── time/ clock.dart (server-offset aware, Dhaka business date)
    │   ├── format/ money, digits, amount_in_words_bn/en, dates
    │   ├── device/ device_id, integrity, oem_battery_guide
    │   ├── theme/ tokens.dart, color_scheme.dart, status_colors.dart (ThemeExtension), typography.dart
    │   └── ui/ shared widgets (StatusBadge, MoneyText, SyncChip, DutyChip, AmountKeypad, HoldToConfirmButton, ReasonSheet, EmptyState)
    ├── features/
    │   └── <feature>/
    │       ├── manifest.dart
    │       ├── <feature>.dart        # public barrel
    │       └── src/ domain/ · data/ (dao, repository, sync_handler) · application/ (use cases) · presentation/ (screens, widgets, controllers)
    └── l10n/ app_bn.arb · app_en.arb
```

## 5. Offline sync engine

### 5.1 Write path (e.g. Record Collection)
```
RecordCollection(input):
  validate (amount > 0, method, txn regex, plan)
  key = uuidv7()                                  // generated ONCE here
  receiptNo = receiptBlocks.next()                // transactional increment
  geo = locationEngine.currentFix(timeout: 20s)   // accuracy, mock flag; a good fix at once, else the best within 20 s (FR-M-143)
  DB transaction:
     insert collections(clientId=key, status='queued', …)
     insert outbox(mutationId=key, entity='collection', op='create', payload, createdAt, attempts=0, state='pending', dependsOn=[visitClientId?])
     update cash_position (local unsynced cash += amount if cash)
  syncEngine.kick(reason: 'money')                // immediate attempt if online
```

### 5.2 Push
- Outbox processed FIFO by `createdAt`, respecting `dependsOn` (a note waits for its visit; collection with photo doesn't wait for photo upload — photo links later by `photoMediaId` update).
- Batches of ≤ 50 mutations to `/sync/push`; per-item results:
  - `applied` / `replayed` → state `done`, store `entityId` in `id_map`, update entity status.
  - `conflict` → entity status `conflict` + local notification + appears in Problems; outbox item `done` (server owns resolution).
  - `rejected` (validation/permission) → state `failed`, shown in Problems with message; user can edit-and-resubmit for non-money, or "contact manager" for money (never silently deleted).
  - network/5xx → state stays `pending`, `attempts++`, `nextAttemptAt = backoff(attempts)`.
- `Idempotency` guaranteed: mutationId = entity clientId = server idempotency key.
- **Device state (contract 1.57.0, FR-M-089, ADR-M50):** every push carries `deviceState` {outboxPending, mediaPending, mediaFailed, locationPermission, gpsOn, batteryOptimized} and every pull the same as query parameters (`DeviceStateReader`, `core/sync/device_state.dart`). Unknown values are left out; reading it never fails a sync. `X-Client` is on every call (dio interceptor).

### 5.3 Pull
- After every push, and on schedule: `GET /sync/pull?cursor` loop until `hasMore=false`; handlers per entity upsert/delete in one transaction per page; cursor saved after commit.
- Local unsynced edits win for display until their mutation completes (e.g. a queued collection still shows as "queued" even if pull brings older collection list).
- `410 CURSOR_EXPIRED` → bootstrap (paged), keeping outbox untouched. After the last page, stored rows of a `SnapshotSweepable` entity (customers) that the snapshot did not send are deleted through their pull handler, which keeps anything with unsent work (FR-M-128). A snapshot stopped part-way removes nothing; a first-login snapshot never sweeps.
- Pull also refreshes permissions, flags, settings, cash position, server time offset.

- **Fresh pull (contract 1.56.0, FR-M-088, ADR-M49):** only the user's pull gesture on Home and the customer list calls `SyncEngine.freshSync()`: "Sync now" whose first `/sync/pull` page carries `fresh=true`, so field-api runs a short ERP sync (≤ ~8 s, skipped when the last one is < 60 s old) before answering. The page's `erpSync` becomes a `FreshPullResult` (`core/sync/fresh_pull.dart`) for the result line, and `erpSync.lastSyncAt` is kept in `kv` (`sync.erpLastSyncAt`) for Home's "ERP আপডেট …" line. A failing ERP never fails the pull. Periodic, push-started and other screens' syncs never send `fresh`.
- **Data-only "sync" push (1.56.0):** `{type: sync, reason: erp, customerId}` (collapse key `sync`) goes to `PushSyncTrigger` (`core/notifications/push_sync.dart`): a normal `kick(reason: 'push')`, at most one start per 15 s with one trailing run for a burst, never a notification. The FCM transport (FR-M-091) hands every data message to `PushRouter`, which tries this trigger first.
- **Push transport (FCM, FR-M-091, ADR-M52):** `core/notifications/push_service.dart` (`PushService`, `PushTransport`, `NoPushTransport`) and `fcm_transport.dart` (`FcmPushTransport`, `initFirebasePush`, background handler). `main.dart` initialises Firebase (never in demo); without `google-services.json` it answers false and the app runs with `NoPushTransport`. At session ready `PushService.start()` creates the channels (`promises`, `tracking_alerts`, `general`), registers the token (`POST /devices/push-token {deviceId, fcmToken}`, again on `onTokenRefresh`, retried on resume / network back) and listens. Message paths: **in front** `onMessage` → `PushRouter.route(data)`; a visible message nobody owns → `ReminderScheduler.showNow` on its channel. **In the background, app process alive** → the top-level `firebaseBackgroundHandler` (own isolate, no DB) forwards the data over `IsolateNameServer` port `howlader_push` to the app's isolate → router (Android already showed any notification). **App not running** → `tracking.wake` is taken by the native `TrackingWakeReceiver` (same `c2dm RECEIVE` broadcast as firebase_messaging's receiver) which starts `LocationTrackingService` (reason `wake`) when the duty flag is set; `sync` waits for the pull at the next app open; visible messages are shown by Android (default channel `general`). Logout → `PushService.stop()` deletes the token.

### 5.4 Media
`media_queue` row per captured file: `{ localPath, kind, sha256, size, ownerClientId, state }` → `POST /media/upload-url` → PUT to presigned URL (chunk-free, ≤ 250 KB) → `confirm` → enqueue `update` mutation linking `mediaId` to visit/deposit. Retries independently of data sync; Wi-Fi not required.
Retry triggers (FR-M-069, FR-M-089): backoff 30 s · attempts² (≤ 15 min); after each sync that reached the server; network back (failures that were `NETWORK` / `TIMEOUT` go at once); app open and resume (`MediaService.recover()`, which also re-links confirmed selfies whose `attendance_selfie` never went); Retry in the sync centre. A photo failing 3 times in a row is listed under Problems. Rows are never deleted while unconfirmed. An attendance event with a queued selfie says `selfiePending: true`; the selfie's row is written in the event's transaction.

### 5.5 Location (phase 2)
`LocationEngine` emits fixes → `filters.dart` (accuracy ≤ 50 m, speed ≤ 120 km/h, dedupe) → `duty_guard` (only if on duty and within shift + 3 h) → `location_queue` → batch upload every 2 min when online (or 100 points) gzip; cap 20,000 points (drop oldest **stationary** points first). Sampling profile from settings, chosen by activity: `in_vehicle/on_bicycle` 15 s/25 m · `walking` 45 s · `still` 180 s · stationary near customer pin 180 s and raise "visit suggestion" after dwell ≥ 5 min within 60 m.

Tracking that does not stop silently (FR-M-090, ADR-M51, contract 1.58.0): the native `LocationTrackingService` (foreground, `stopWithTask=false`, restarted by `TrackingBootReceiver` after boot / update) queues location **state events** while on duty (`native_location_states.jsonl`: GPS on/off, permission, service start/stop, killed, boot, battery saver, mock; rules in `TrackingStates.kt`) and sends them with the tracking token as `states` on the points upload or on POST /location/state; the app sends the same queue with the access token when open (`LocationTracker.sendBufferedStates`). GPS off on duty → a high-priority alert every 3 min whose tap opens the one-tap enable dialog (`MainActivity`, Play services `SettingsClient`). No point for 5 min → one fresh fix (heartbeat point). The watchdog's `tracking.wake` push (via `PushRouter` → location's `PushMessageDef`) restarts the service and reports the state, on duty only; `tracking.alert` is shown in front. Point buffer (FR-M-141, rules in `PointBuffer.kt`): the service appends points to `native_location_points.jsonl` under one shared lock (also used by `MainActivity`), uploads them in batches of ≤ 500 (each batch held in an in-flight file until answered, so a killed process loses nothing), splits a batch answered 400 once and sets aside what is refused again (`native_location_points_rejected.jsonl`, counted per day); a state-event batch answered 400 is set aside the same way (`native_location_states_rejected.jsonl` natively, kv `location_states_set_aside` in the app), counted per day and shown on the Me card, never deleted and never touching points, keeps points refused as "not yet" (`retry: true`; OFF_DUTY/FUTURE_TIME from an older server) for a bounded number of retries, waits (≤ 1 h) until the app says the day's work-in is on the server (`setWorkInConfirmed`), and caps the buffer at 20 000 points (oldest dropped only after failed uploads, counted and logged). The app imports native points by claim → one transaction → `clearBufferedPoints(count)`; `trackingBufferStats` feeds the Me card. While the native service runs it is the only collector: the app's stream feeds the screen but stores no points. `LocationGateScreen` blocks the app until permission is "Allow all the time" and GPS is on; `core/location/action_location.dart` holds visits, collections, promises and on-duty prospects back without a fix while `tracking.requireLocationForActions` is on. Since FR-M-144 (ADR-M67) every state event also carries `precise` (contract 1.96.0), and a switch between precise and approximate location is a `permission_changed`; the duty gate has a precise step.

**Fix accuracy (FR-M-143, ADR-M66):** `core/location/fix_quality.dart` grades a fix (good ≤ 50 m, weak ≤ 150 m, poor, unknown = no accuracy / 0.0 / the 1 000 m marker) and answers "at the pin?" accuracy-aware (`pinCheckOf`: near when distance + accuracy ≤ radius, far when distance − accuracy > radius, else uncertain; the contract's `pinCheck` values). `GeolocatorLocationEngine.currentFix` asks for single fixes a second apart (`bestFixWithin`): a good one ends the wait, otherwise the best one heard by the timeout is returned. Screens show the grade with `core/ui/fix_quality_view.dart` (`FixBanner`, `FixQualityLine`, `savedWithFix`); nothing is held back for a rough fix. Payload `geo` is the contract GeoFix `{lat, lng, accuracyM, mock, fixAt}` (also a map pin's `deviceGeo`); the server's `pinCheck` on visits and collections is response-only, stored from pull. `currentFixProvider` (distances on lists) reads nothing unless `locationAllowedFor` (attendance; the tracking rule), and a last known position only when recent by the server clock.

### 5.6 Conflict display
Collections show status chip: queued (pending) · sent (pending, "ERP-তে অপেক্ষমাণ") · posted (paid, with ERP receipt no.) · conflict (overdue colour, "ম্যানেজার দেখছেন") · resolved (paid/neutral with resolution text) · voided.

### 5.7 Maps (FR-M-142, ADR-M65)
- **One component.** Every map is `core/map/app_map.dart` `AppMap`; a screen passes its centre/zoom/fit, its callbacks and its layers (`children`). `AppMap` adds the tile layer (none when `mapTilesEnabledProvider` is false: tests, screenshots), min/max zoom of the service, the attribution (`MapAttribution`, key `map-attribution`) and the fallback notice. No other file builds a `FlutterMap` (tests aside).
- **Config.** `core/map/map_config.dart` parses `MapConfig` (contract 1.95.0) and fills the key into the URL (`resolveTileUrl`; `{key}` and friends; an unknown placeholder makes the source unusable). `map_config_provider.dart`: `serverMapConfigProvider` (last good answer, `kv_settings.map_config`, loaded in `loadAppConfig`, asked again at sign-in and after a successful sync at most hourly) → `mapConfigProvider` (server answer, else `/meta/app-config.tileProvider`, else OSM) → `activeMapSourceProvider` (primary, or `fallback` once `mapFallbackActiveProvider` is set by 6 refused tiles in a row).
- **Cache.** `core/map/tile_cache.dart`: `AppTileCache` delegates to `BuiltInMapCachingProvider.getOrCreateInstance(maxCacheSize: 200 MB, overrideFreshAge: 30 days, tileKeyGenerator: URL without key)`. Size = the files under `<app cache>/fm_cache`; clear = `destroy(deleteCache: true)`. Only map pictures live there: clearing never touches unsynced data.
- **Offline areas.** `core/map/offline_area.dart`: plan (customers' box, zooms, tile count, size estimate, refusals) and download into the same cache, only when `MapConfig.offlineAllowed` (server says allowed, never public OSM). UI: `features/map/src/offline_map_screen.dart` (`/offline-map`, Settings → Display).
- **Customer map.** `customerPinsProvider` works the pins out once per change of customers / filters / day (status computed before the sort); the screen memoises the `Marker`s by pins + selection and groups them with `gridCluster` (56 px cells) below zoom 16. The pin screens keep the point in a `ValueNotifier`, so moving the map rebuilds only the panel.

## 6. Handover on device
Pull delivers `handover` (pending) → banner + push → summary screen → accept/reject (`handover_decision` mutation; requires online, because it changes scope — offline shows "ইন্টারনেট প্রয়োজন"). After acceptance pull brings new customers; for the outgoing staff, tombstones remove customers **only after** their pending mutations for those customers are synced.

## 7. Security on device
SQLCipher key: random 256-bit, stored in Keystore-backed secure storage. Tokens in secure storage. PIN hashed (argon2 / PBKDF2 with device salt) — never sent to server. App lock after 5 min in background. FLAG_SECURE on collection/cash screens (setting). Network security config: HTTPS only, certificate pinning to API host (with 2 backup pins) — optional per OD-M04.

## 8. Build & distribution
Flavors dev/staging/prod with different app ids and API URLs. Release APK signed with upload key in CI secrets (never in repo). Distribution: Google Play internal/closed testing track (recommended; enables in-app updates) or managed APK download page (OD-M01). Version: `major.minor.patch+build`; `minAppVersion` enforced by field-api.

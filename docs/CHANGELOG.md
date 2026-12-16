# Changelog — staff-app

## [Unreleased]

### Fixed (CI 2026-12-16: the APK job failed on main twice)
- "Build live APK" failed on main (334fb6f, b95ebd1): Maven Central answered 429 "Too Many Requests" while Gradle fetched the Kotlin build plugins (kotlin-gradle-plugins-bom 2.2.20). No app code was involved. The apk job now keeps a Gradle cache (setup-java `cache: gradle`), and a build refused for a download is tried again after 1 and 3 minutes; any other failure stops at once.

### Fixed (owner report 2026-12-16: the office could not see who made a promise; FR-M-164)
- **Contract 1.106.0 pinned.** On the needs-attention inbox a broken promise now says who recorded it ("Promise করেছেন …", the new `context.maker`) and, when that is someone else, who follows it up ("দেখবেন …", the assignee in `context.staff`); the item's sheet has both rows. Items raised before 1.106.0 show the staff member as before.
- The office promise list now says "Promise করেছেন …" with the name (and branch) of whoever made it, staff or office. Before, a promise made by the office or a colleague showed the customer's assignee.
### Fixed (production bug 2026-12-16: Home refresh could stay old on some phones; FR-M-163)
- A sync run sent the queue first and stopped at the first push error, so a phone whose queue the server kept refusing never pulled again: Home pull-to-refresh "ran" and nothing changed, while the customer page (its own request) was fresh. The pull now runs anyway; the queue keeps its items and the error still shows.
- A record the phone could not store was skipped and the pull moved on, so it stayed old until opened. It is now remembered, and a customer among them is fetched on its own after the pull.
- After this update each phone takes one full snapshot (upserts only; nothing unsynced is touched), so phones that fell behind catch up without signing in again.

### Fixed (production bug 2026-12-16: due-today customers missing until opened; FR-M-162)
- Different phones showed different "due today" counts, and pull-to-refresh did not bring the missing customers; opening the customer did. The phone took "due today" from the server's badge as it was when the customer row was last pulled, and the delta pull only re-sends rows that changed, so a customer whose installment became due because the date moved on kept yesterday's badge (and one due yesterday stayed "due today"). Due today and overdue now follow the row's next due date and today's Dhaka date on Home, the customer list filters, badges, map pins and the overdue days shown. No data is removed; no schema or contract change.

### Added (pin screen: the server's suggested address for the pin point; FR-M-161)
- Under the distance line the pin screen shows "এখানকার ঠিকানা (প্রস্তাব): …" from `GET /geocode/reverse` (contract 1.97.0) once the pin rests; a suggestion only, nothing stored. (Docs entry was missing from #161.)

### Added (UX audit item 16: "দল আজ" on a manager's Home; FR-M-160)
- A holder of report.view sees a "দল আজ" card on Home: each staff member's visits today and their field money, ERP-posted and pending apart. A row opens that person's figures; "সবাই" opens the staff page. It is a Today card of the admin feature, so Home and its branch work list are unchanged. Field staff never see it; offline, on a 403 or a failure it is simply not shown. Test: `test/flows/team_today_test.dart`. Manager screenshot goldens are generated in CI.
### Added (UX audit item 18: "এখনই দেখুন" on the office hub; FR-M-159)
- At the top of the office hub, the entries that have something waiting now (from the summary counts) are chips with their count, one tap to open; the tiles below are unchanged. No strip when nothing waits or an older server sends no summary. Test: `admin_summary_test.dart`.
### Changed (UX audit item 17: dashboard figures open their list; FR-M-158)
- On the office dashboard and hub, a figure with a list behind it is now a 48 dp button (with a chevron) that opens that list: on duty → live staff, present/late/absent/on leave → attendance, visits, promises due, pin approvals, the cash figures → cash, collected today → collections. Overdue has no list yet and stays as it was. Test: `admin_flow_test.dart`.

### Added (owner request 2026-12-14: an invoice's payments, date by date; FR-M-157; no contract or schema change)
- On a customer's invoice the next installment to pay is marked "পরের কিস্তি", and under the installments a new part "এই চালানের টাকা" lists the ERP payments of that invoice (date, amount, receipt, who collected) with the installments the ERP put each on, then the field collections the ERP has not posted yet, apart and never added together. Where the ERP did not say which installments a payment went to, the row says so; the app never works it out. Tests: `test/features/invoice_payments_test.dart`.

### Changed (UX audit item 20: approvals without empty parts, leave with context; FR-M-156; contract 1.100.0 leave fields wired)
- The approvals screen no longer shows a part with nothing in it; when nothing waits anywhere one line says so. A leave request now says "এ বছর আগে N দিন ছুটি নিয়েছেন" and, for each overlap, "একই সময়ে ছুটিতে: name (dates, মঞ্জুর/অপেক্ষায়)". The test that counted four "nothing waiting" lines now checks the same facts in the new form (the empty parts are gone, lp-2 still waits). Tests: `admin_ops_flow_test.dart`.

### Changed (UX audit item 19: live staff, one row per person; FR-M-155)
- The office live staff screen had two lists (tracking health, then last locations) that named the same people twice. Now each person is one row with both, tracking problems first, then the healthy, then anyone the server located without a tracking row. A call button sits on the row only for someone on duty and only for a holder of `user.view`; a tap still opens the staff sheet with everything it had. Fake server: the staff list carries `phone` as the contract's `User` does. Test: `admin_live_test.dart`.

### Changed (UX audit item 21: office collections by stage and by collector; FR-M-154; contract 1.98.0 `totalsByStage` wired)
- The office collections list shows the server's three figures for the whole filter: "ERP তে জমা ৳X (n)", "ERP তে বাকি ৳Y (n)" and, when there are any, problems, side by side and never added. The rows are grouped by collector with their own posted and waiting money (most money first), and a row still waiting for the ERP says for how long ("২ ঘ ১০ মি ধরে অপেক্ষায়"). Fake server answers `totalsByStage` as field-api counts it. Tests: `admin_ops_flow_test.dart`, `test/features/admin_collection_groups_test.dart`.
### Changed (owner wording decision 2026-12-14: "promise" and "হাজিরা"; FR-M-152)
- Every Bangla "প্রতিশ্রুতি" is now "promise" ("Promise" at the start of a text, suffixes after a hyphen: "promise-এর"), and every "উপস্থিতি" is now "হাজিরা" (the attendance screen's title and button, its history, the leaderboard note). Glossary updated; tests that held the old words now hold the new ones. Screenshot goldens with these words change in CI.

### Added (UX audit item 7, part 2: call or ask the manager from a problem card; FR-M-153; contract 1.105.0 pinned)
- Under a collection conflict, the branch manager from `GET /collections/contacts` (contract 1.105.0): "ম্যানেজারকে কল করুন (করিম উদ্দিন)" when the owner lets the server share the phone (`collections.shareManagerPhone`, off by default); otherwise "ম্যানেজারকে জানান (…)" opens the in-app request about that customer (only while requests are on for the user). Offline, on an older server or on any error there is no button; the hint and "keep the receipt" stay. An online lookup only; nothing is stored. Fake server: the contacts route with test hooks. Tests: `conflict_card_test.dart` (shared phone, default, 404, offline).

### Added (UX audit item 8: a glossary for the Bangla UI; FR-M-152)
- `docs/10-glossary.md` and `tool/l10n_glossary.dart`: which Bangla word to use per idea, which English names stay, and the owner's own words (Promise, "ফেরত পণ্যের customer", and the HR words that wait for the owner: unchanged). `dart run tool/check_l10n.dart` (CI) and `test/tool/l10n_glossary_test.dart` now fail on any other English word in a Bangla string. One stray word fixed: "সার্ভারে এই customer…" → "সার্ভারে এই গ্রাহক…". Two open questions for the owner are written there (promise / প্রতিশ্রুতি; হাজিরা / উপস্থিতি).

### Changed (UX audit item 6: one clear sync chip; FR-M-151)
- Offline, the chip says what waits on this phone ("অফলাইন · ফোনে ৩টি"). A problem while offline still shows the problem count, with a small offline icon; TalkBack reads both. A tappable chip is now a 48 dp target (it was 36 dp) and keeps its look. The Today problems banner is kept, so nothing that worked before goes away. Test: `test/flows/sync_chip_test.dart` (360 dp at text 1.3).

### Changed (UX audit item 9: Bangla times without AM/PM; FR-M-150)
- In Bangla every time now reads as people say it: "সকাল ৯:০৮", "দুপুর ১:১৫", "বিকেল ৪:৩০", "সন্ধ্যা ৬:৪৫", "রাত ১০:০০" (also on the receipt and in "date, time"). English keeps "9:08 AM". A staff member's phone in the office people screen follows the chosen digits.
- Test expectations that held the old Bangla "AM" wording were updated to the new words (`login_errors_test`, `attendance_month_view_test`, `admin_flow_test`); the English ones are unchanged. New `test/core/time_format_test.dart` (every boundary, Dhaka midnight).

### Fixed (UX audit item 13: cash in hand names and receipts; FR-M-149; display only)
- Cash in hand showed the server's placeholder ("গ্রাহক c-1001") and receipt numbers cut with "…". A line now shows the customer's name as this phone holds it (the server's only for a customer not on the phone) and the whole receipt number, on two lines if it must. Test: `cash_in_hand_offline_test.dart` (360 dp at text 1.3).

### Changed (UX audit item 7: problem cards say what to do; FR-M-148; schema 31; contract 1.100.0 fields wired)
- A collection in conflict now says what happens next (`resolutionHint`: "ম্যানেজার গ্রাহকের সাথে যাচাই করে সিদ্ধান্ত নেবেন।", "ইআরপির দিকে একটি সমস্যা আছে; অফিস ঠিক করবে।", "আপনার পরিবর্তন ম্যানেজারের অনুমোদনের অপেক্ষায়।"), when the office was alerted (`notifiedAt`), and always "রসিদ রেখে দিন। আবার টাকা নেবেন না।". An older server's conflict reads exactly as before; an unknown hint shows its raw key.
- Schema 31: `collections.conflict_hint` and `collections.conflict_notified_at` (nullable, added only when missing; nothing unsynced is touched), filled from the push answer and from pull.
- The amount and receipt number on the card wrap on a narrow phone or large text instead of overflowing.
- Tests: `test/flows/conflict_card_test.dart`, `offline_sync_flow_test.dart` (hint kept), migration test from schema 30.

### Fixed (tracking state events: a refused batch is set aside and counted, never blocks the rest; FR-M-090)
- When the server answers 400 to a batch of location state events, only that batch is set aside on the phone with the reason and counted, instead of being sent again for ever and holding back every later event. The app keeps it under `location_states_set_aside` (the newest 2,000 events, with a count for the day); the native service keeps its own in `native_location_states_rejected.jsonl` (counted, logged). Before, the native service dropped such a batch. The Me card says "আজ সার্ভার Nটি অবস্থার খবর (GPS, অনুমতি) নেয়নি — সেগুলো ফোনে আলাদা করে রাখা আছে". Location points never take this path, and duty never depends on state events. The fake server accepts `precise` (contract 1.96.0). Tests: `tracking_watchdog_flow_test.dart`, `tracking_reliability_flow_test.dart`.

### Added (UX audit items 1–3: Home v3.1; FR-M-145..147, ADR-M68; no schema change, no contract change)
- **Done today folds away (item 1).** A customer of the promised / due / overdue groups with a collection, visit or promise saved today on this phone moves into "হয়ে গেছে (N)" at the end of the list: one tap shows the same rows with Collect; the counts and chips say what is left; a voided collection does not count; the bad-tag and broken-promise lenses stay whole. New extension point `WorkLogSourceDef.handledCustomers` (collections, visits, promises), merged by `homeDoneIdsProvider`.
- **Day line and ERP split (item 2).** The work-counts card says "আজ X/Y জন গ্রাহক হয়ে গেছে" with a bar once something is done; the Collected panel shows "Posted in ERP" and "Pending in ERP" as two separate numbers, never summed.
- **Next customer (item 3).** On duty only, the nearest open customer in a card right after the alerts, with Collect and Navigate. The grid and the order of Home stay as the owner set them (ADR-M59).
- Tests: `test/features/home_work_test.dart` (done split, lenses, next customer), `test/flows/home_done_test.dart` (visit, collection and voided, promise in Bangla dark 1.3 with TalkBack expanded state, day line and ERP split, next customer on and off duty, 48 dp buttons).

### Added (GPS audit plan C: precise location for duty; FR-M-144, ADR-M67; contract 1.96.0 `precise`; no schema change)
- **Precise-location step in the duty gate.** With only "approximate" location allowed (Android 12+), points and pins can be off by kilometres. On duty the gate now shows "সঠিক লোকেশন (Precise) চালু করুন" / "Turn on precise location" with a plain guide (what is wrong, which button, and in settings: Permissions → Location → "Use precise location"). The button asks Android again (it offers "Precise"); when Android does not ask, it opens the app's settings. The gate opens by itself when the user comes back. Steps 1–3 keep their numbers; the precise step shows only while it is missing. Off duty nothing changes (never blocked, CLAUDE.md §2.6).
- **The office learns about approximate location.** The native service writes `precise` (contract 1.96.0) on every `LocationStateEvent`, and a switch between precise and approximate is reported as `permission_changed` (it was invisible before). A value stored by an older build compares equal for precise location, so updating the app reports nothing by itself.
- ADR-M66 records the coordinator/owner decision of 2026-12-14: a fix taken at the moment a staff member acts (tag, deposit, map "my location", save-time fixes on collect, visit, promise, prospect) is kept at any time (field-api ADR-087); only background tracking and passive list reads are on-duty only.
- Tests: `TrackingStatesTest.kt` (`preciseWire`, `permissionKey`, `precise` in the JSON line), `test/core/location_gate_test.dart` (precise step order, guide, gone on resume, off duty never blocks, Bangla dark 1.3 with a 48 dp button).

### Fixed (GPS audit plan B: every fix graded and shown with its accuracy, accuracy-aware "near the pin", distances only on duty; FR-M-143; schema 30; field-api contract 1.101.0 pinned; only 1.96.0 geo fields wired)
- **Every fix says how good it is.** One rule in `core/location/fix_quality.dart`: good ≤ 50 m, weak ≤ 150 m, poor above, or **unknown** (no accuracy, Android's 0.0, or the 1 000 m marker of ADR-M64). It is shown in words with its ±m, colour and icon, never colour alone, and an unknown accuracy reads "নির্ভুলতা অজানা" / "Accuracy unknown", never "±1 000 m". The collect review used to say "অবস্থান … মি নির্ভুল" in green for any fix, ±1 500 m too; it and the visit screen now show `FixBanner` (grade, ±m and whether it is at the pin; "তবুও সেভ করা যাবে" for a poor or unknown fix). The promise sheet shows the fix line; the saved snacks of work-in, work-out, prospects, deposits and tags add the grade; the map pin screen adds it to the phone's distance line; the office's visit sheet says "accuracy unknown" instead of "±0 m".
- **Nothing is blocked by a rough fix (owner rule).** No new question or dialog: every save path stays as before, including `tracking.requireLocationForActions` and its dialog for no fix at all.
- **A better fix when the first is rough.** `currentFix` takes a good first fix at once; after a weak, poor or unknown one it keeps asking for fresh fixes (single requests, a second apart) up to the same timeout as before and returns the best; never longer than before. A fix without accuracy is sent as 1 000 m (rough) instead of 0.0 ("perfect"), also from the free tracking stream.
- **"Near the pin" takes the accuracy into account.** Near only when distance + accuracy ≤ radius, far only when distance − accuracy > radius, otherwise uncertain (`pinCheckOf`, mapped to the contract's `pinCheck` values). The far-from-pin question is asked in exactly the same cases as before (never stricter); when it is uncertain it says "about … (location ±… m)".
- **Contract 1.101.0 pinned (the 1.96.0 geo changes wired; 1.97–1.101 need nothing here).** `pinCheck` is computed by the server and returned on visits and collections (response only; the app sends nothing new). It is stored from pull (`visits.pin_check`, `collections.pin_check`, schema 30) and shown on the customer timeline; the office's visit list uses it (new kinds "uncertain" and "no pin"), an older server's rows read as before. A map pin's `deviceGeo` now sends `fixAt` (the contract's GeoFix field) instead of `capturedAt`, which the server dropped; both are optional, so older servers are unaffected.
- **Distances only on duty (ADR-M66, CLAUDE.md §2.6, audit L2/L8).** `currentFixProvider` reads no location unless `locationAllowedFor` (the same rule as tracking: on duty; a break only with `location.trackDuringBreak`) and uses the last known position only when it is recent by the server clock. Off duty Today and the customer list work without distances and say "ডিউটি শুরু করলে দূরত্ব দেখাবে" / "Distances show once you start duty" (not shown to users who give no attendance).
- Tests: `test/core/fix_quality_test.dart` (16), `test/flows/fix_accuracy_flow_test.dart` (11), migration test from schema 29, updated `pin_correction_flow_test` (fixAt) and `attendance_submit_feedback_test` (snack with the grade).
### Changed (map audit 2026-12-13: one map for every map; FR-M-142, ADR-M65; contract 1.95.0; no schema change)
- Offline download has a hard client cap of 3,000 tiles per download and a short pause between tiles, whatever the server allows, so a download can never hammer a provider. The contract gives no rate or tile-count limit yet.
- **One map component.** The seven maps (customer map, pin screen, place move, admin pin approval, admin live map and route, admin visit) are now `AppMap` (`lib/core/map/app_map.dart`). Every marker, tap, key and layer they had is kept. Each shows the map service's attribution at all times, and uses the service's min/max zoom (L6).
- **The server picks the map.** `GET /maps/config?client=app` (contract 1.95.0, `FieldApi.mapsConfig()`) is asked at sign-in and after a sync (at most hourly). The last good answer is saved on the phone and used at start, offline too. A 404 (older server), an error, an unknown provider or an unusable answer keeps the saved one, else `/meta/app-config.tileProvider`, else OpenStreetMap as before. The key is filled into the URL (`{key}` with `apiKeyRef` from the old config too). Before, a `{key}` URL left the map blank. A vector-only service draws the OSM fallback. The User-Agent names the real app id `bd.howlader.staff_app`.
- **OSM fallback.** When 6 tiles in a row are refused or broken, every map switches to OpenStreetMap for the rest of the run and says "মানচিত্র সেবা পাওয়া যাচ্ছে না, বিকল্প মানচিত্র দেখানো হচ্ছে". A missing network never switches.
- **Tile cache.** flutter_map's own cache is set explicitly: at most 200 MB, a tile counts as fresh for 30 days, and tiles are stored under their URL without the key.
- **Customer map is lighter.** Pins are worked out once per change of customers, filters or day (no status inside the sort comparator). The markers are reused until the selection changes. Zoomed out, pins in one place are a count bubble that zooms in when tapped (grid clustering in Dart; `flutter_map_marker_cluster` has no version for latlong2 0.10). The pin and place-move screens no longer rebuild the whole map on every move; only the panel follows.
- **Settings → Offline map ("অফলাইন মানচিত্র"):** the space the map pictures take, and "Clear map cache" (only pictures; no work is touched). "Download my area" (the box of my customers' pins, zoom 10 to the allowed maximum, estimate, progress, cancel) appears only when the config's `offline.allowed` is true. It is never offered for public OSM tiles.
- **Navigate (L7)** tries Google Maps turn-by-turn (`google.navigation:`) first, then the `geo:` link, then the web, with the same message when nothing opens.
- Fake API answers `GET /maps/config` (OSM in the demo; test hooks for another answer or status). Tests: `test/core/map_config_test.dart`, `test/flows/app_map_test.dart`, attribution checks added to the map, pin, place and admin flow tests.

### Fixed (GPS tracking audit 2026-12-13: break pause, no silent point loss, one collector; FR-M-141; no schema change, contract unchanged — compatible with field-api 1.96.0 `retry`)
- **A break pauses tracking.** Unless the office sets `location.trackDuringBreak`, the native service and the stream stop at break start and start again at break end; the Me card says "on break — location off" and the health check no longer calls a paused break a problem.
- **Uploads in batches of ≤ 500 (H2).** The native service sent the whole buffer in one request; over 500 points the server answered 400, the batch was put back and failed again for the rest of the day. It now sends at most 500 points per request, oldest first, until the buffer is empty. A batch answered 400 is split once in halves; a half refused again is **set aside** in `native_location_points_rejected.jsonl` with the reason and counted, never retried for ever and never deleted. The buffer keeps at most 20 000 points: only after uploads failed are the oldest removed, counted and written to a local log (`native_tracking_log.txt`). Pure rules in `PointBuffer.kt`.
- **Points before the work-in reaches the server are no longer lost (M1).** The answer's per-point `rejected[]` is read: `retry: true` (field-api 1.96.0) and, from an older server, OFF_DUTY and FUTURE_TIME are kept and sent again (30 times at most, then set aside); any other refusal is final and set aside and counted, except DUPLICATE (already on the server). The app tells the native service when the day's work-in is on the server (`setWorkInConfirmed`); until then the service keeps its points on the phone, at most one hour.
- **No point lost between the buffer and the upload (M2).** One lock guards every access to the point files (the location callback, the upload thread and the app). A batch being sent sits in its own file and goes back into the buffer if the process dies. The app reads native points without removing them, saves them in one transaction and only then confirms their number (`clearBufferedPoints`); points read but never confirmed go back to the service after 10 minutes.
- **One collector at a time (M3).** While the native service runs, the app's geolocator stream only feeds the screen (last point, visit suggestions) and stores no points; it records again only when the native service is not running. A network fix next to a GPS fix less than 30 s old is left out. A fix without an accuracy is no longer sent as 0.0 ("perfect"): the contract requires `acc`, so it goes as 1 000 m (kept for the live map only).
- **Me card:** points waiting on the phone, set aside today and removed today are said in plain words (bn/en), only when there are some (`trackingBufferStats`).
- **Smaller fixes:** the age of the phone's last known position is judged by the server-corrected clock (L1); a refused foreground start at boot or from the background (Android 12+/14+) is caught, reported as `service_stopped` and the service stops cleanly instead of crashing (L4); Tecno, Infinix and itel get their own battery guide (Phone Master) (L5).
- Tests: `android/app/src/test/.../PointBufferTest.kt` (13 JVM tests), `test/flows/tracking_reliability_flow_test.dart` (12), plus the break tests in `test/flows/tracking_watchdog_flow_test.dart`.

### Fixed (UX audit 2026-12-13, quick wins: FR-M-140; no schema or contract change)
- **Sync centre names every item.** Each type of the contract's `SyncMutation.entity` has its own name and icon. Before, nine of them (requests, request comments, prospects, phone numbers, contact attempts, pin proposals, attendance photos, notice reads, finished tasks) all showed as "অন্যান্য". A collection's edit or withdrawal shows as the collection (money). A test reads the enum from the pinned contract, so a new type cannot be left unnamed.
- **No dead-end errors.** Today's work list and the promises screen said only "something went wrong". They now say the phone's data could not be read, that nothing was deleted, and offer "আবার চেষ্টা করুন".
- **English counts:** "1 problem", "1 customer", "1 day" and so on (ICU select on the formatted count), instead of "1 problems".
- **Smoother lists:** a new GPS position no longer closes and reopens the whole customer query. Only the distances are worked out again.
- Tests: `test/features/sync_labels_test.dart`, `test/features/l10n_plurals_test.dart`, plus the customer and Today suites.

### Changed (FR-M-133 follow-up and field-api 1.93.0/1.94.0 adoption; no schema change)
- The Me tab's profile card names the user's branch, with the same names the top bar shows (from the customers on the phone; the server sends only branch ids with the user). A branch whose name is not known is left out.
- Contract 1.94.0: `GET /attendance/me/month` `exempt: true` marks the month "attendance not required"; an older server's null summary still does.
- Contract 1.93.0 needs no app change: the broadcast snapshot (last 60 days) arrives through the normal sync. Office users already read every notice from `GET /broadcasts` (FR-M-131). `GET /broadcasts/{id}` is not used yet: the notice page reads its text from the list.
- Tests: `test/flows/me_sections_test.dart`.

### Added (owner request 2026-12-13, admin control in the app: a staff member's daily target; FR-M-139; no schema or contract change)
- On Targets → Daily (field), tapping a person opens their daily field target (`/admin/targets/daily/:id`, `target.view`). It shows today's target (amount and visits, or "day off") and whose it is: personal, or the branch default (icon and word). It also shows the branch default, a banner for a change set for a later day, and every personal change newest first (`GET /targets/users/{id}/history`): the amount and visits or "back to the branch default", the start day ("starts later" when ahead), who made it and when, and the reason. Today's target comes from `GET /targets` for the picked branch, or else the person's own branch from their history.
- With `target.manage`, "Set target" opens a sheet prefilled with today's target. The amount is typed in taka on the money keypad (Bangla or Latin digits, parsed with `parseMoneyInput` to poisha, 0 or more). Visits are 0–100, whole or one decimal. The start day is today or later (date picker from the app clock; today is not sent, the server's default). The reason is 3–300 characters. Each check is said in words, and nothing is sent until all pass. The confirmation names the person, the amount and visits ("প্রতিদিন ৳5,500.50 আদায় ও 22টি ভিজিট"), the start day and the reason (`PUT /targets/users/{id}`).
- "Use the branch default" shows when a personal target is in force or set for a later day. It is confirmed with the branch default and a reason of 3–300 characters, and applies from today (`POST /targets/users/{id}/clear`).
- After either action the page and the daily list are read again. Refusals in words: 422 `TARGET_IN_PAST`, 404 as "not active field staff in your scope" (`TARGET_NO_STAFF`), 403 as "no permission"; the sheet stays open after a refusal. The monthly ERP target (`setMonthlyTarget`, `PUT /hr/targets`) is a different thing and is unchanged.
- Online only like the rest of the Admin tab (ADR-M55, an ADR-M08 exception). `FieldApi.setUserTarget`, `clearUserTarget` and `userTargetHistory` added.
- Tests: `test/flows/admin_user_target_flow_test.dart`, `test/features/admin_user_target_rules_test.dart`. Fake API: `GET /targets` now follows stateful personal target changes, and `PUT /targets/users/{id}`, `POST …/clear` and `GET …/history` are added (TARGET_IN_PAST, 404, one-shot refusal).

### Added (owner request 2026-12-13, admin control in the app: move customers to another staff member; FR-M-138; no schema or contract change)
- A field staff member's page in the Admin tab has "Move customers to another staff member" (`assignment.manage`). It opens that person's customers, every page, by name (`GET /customers?assignedTo=<id>&sort=name`, `customer.view`). Each row shows name, code, area and the balance (via `core/format`). The rows have checkboxes, a filter by name or code, and "select all" for the rows shown.
- The office picks who gets them (active field staff of the picked branch from `adminStaffProvider`, never the same person) and writes a reason of 3–300 characters. Each missing step is said in words, and nothing is sent until every check passes. A confirmation then names the count and both people ("4 জন গ্রাহক সজীব আহমেদ থেকে মিতু আক্তার-এর কাছে যাবে") and the reason. The move is sent once (`POST /assignments/bulk {userId, customerIds ≤ 1000, reason}`, through `runDecision`, so nothing can be tapped while it goes).
- The server's answer is said in words: "N moved", plus "M were not moved: they were already with that person, or outside your scope" when it skipped some. The person's list is then asked again. Refusals in words: 403 "no permission", 404 "not found in your scope", a 409 without a rule of its own as "these customers' assignments changed meanwhile" (`ASSIGNMENT_CHANGED`), and any other 409/422 rule as the server's reason. After a refusal the pick is kept and the list is read again.
- Online only like the rest of the Admin tab (ADR-M55, an ADR-M08 exception). `Perm.assignmentView` / `Perm.assignmentManage` added; `FieldApi.customersAssignedTo` and `FieldApi.bulkAssign` added. Contract note: `Assignment` (`GET /assignments`) carries only ids, so the list uses `GET /customers?assignedTo=`.
- Tests: `test/flows/admin_reassign_flow_test.dart`, `test/features/admin_reassign_rules_test.dart`. Fake API: `GET /customers?assignedTo=` and a stateful `POST /assignments/bulk` (owners, skipped, one-shot refusals).

### Added (owner request 2026-12-13, admin control in the app: attendance month summary; FR-M-137; no schema or contract change)
- The attendance board has a "Month summary" button. It opens the month of the date on the board for the branch picked in the top bar (`GET /attendance/summary?branchId&month`, `attendance.view`). Each staff member has one row with the server's figures: days present, late, on leave, absent (colour, icon and words), half days (by the late rule and set by an admin), the days the late rule cuts (`lateDeductionDays`, halves), minutes late, overtime and off days worked. A header line gives the month's totals, says "counted up to <today>" for the current month, and says that late cuts are not part of absent. Nothing is counted on the phone.
- Rows are sorted with the most absent first (then most late, then by name). Chips sort by most late or by name, without asking the server again. The arrows go back month by month. The next arrow stops at the current month (the app clock's Dhaka date), and a link with a future month opens the current one.
- A row opens the person's staff page (`/admin/staff/:id?month=`), and the attendance calendar opens on the same month (`AdminStaffMonth` takes an optional `month`). Without `user.view` the rows are shown but do not open.
- Online only like the rest of the Admin tab (ADR-M55, an ADR-M08 exception), kept in `admin_cache` with "as of". Without `attendance.view` nothing is asked; a 403 says "no permission" in words. `FieldApi.attendanceSummary` added.
- Tests: `test/flows/admin_att_summary_flow_test.dart`, `test/features/admin_att_summary_rules_test.dart`. Fake API: `GET /attendance/summary` with figures for the current and the previous month, filtered by branch.

### Added (owner request 2026-12-13, admin control in the app: staff requests; FR-M-136; no schema or contract change)
- The Admin tab has a "Staff requests" entry (`request.view`, shown only while `module.requests` is on). It opens four lists: needs action first (open, reopened, forwarded, in progress), then assigned to me, resolved and closed. Each list shows its count (`GET /requests` `counts`; "assigned to me" from a one-row `assigneeId=me` read), every page is read (`allPages`), and pull to refresh asks again. A row shows the title, who sent it, the type, how long ago, the status (colour, icon and word) and "super admin · very important" for an important one.
- A request's page shows the title, body, sender, type, branch, where it is now (the person or the queue), when it was sent, the resolution note and the full timeline (sent, comments, forwards, assignments, resolved, closed, reopened), drawn by the staff feature's timeline tile through its barrel.
- Actions follow the keys and the server's rules (FR-REQ-004): with `request.manage` (at super admin level only with `request.important.manage`) assign to an active person, forward to the area manager queue, the super admin queue or a person with a note, resolve with a note, close with an optional note, and reopen with a note; the assignee may resolve and the creator may close or reopen. Every action is confirmed first and the page then shows the server's answer. Without `request.manage` the page says so and offers comments only.
- Comments: anyone who sees the request, until it is closed. The `clientId` (UUIDv7) is made when a comment is first sent and reused on every retry until the server takes it, so a retry never adds a second comment.
- Refusals in words: `REQUEST_CLOSED`, `REQUEST_RESOLVED`, `REQUEST_OPEN` (409 `INVALID_STATE`) and `REQUEST_INVALID_TARGET` (422). `askDecision` can now ask for an optional note or a note with its own label, check and length.
- Online only like the rest of the Admin tab (ADR-M55, an ADR-M08 exception). `request.view` opens the Admin tab on its own; `Perm.requestView` / `requestManage` / `requestImportantManage` added; `FieldApi` gains `listRequests`, `getRequest`, `commentRequest`, `forwardRequest`, `assignRequest`, `resolveRequest`, `closeRequest`. The staff side (`lib/features/requests`, offline-first) is unchanged; its barrel now also exports `RequestTimelineTile`, `requestQueueLabel`, `requestTypeIcon` and `requestErrorText`.
- Tests: `test/flows/admin_requests_flow_test.dart`, `test/features/admin_requests_rules_test.dart`. Fake API: stateful office routes for `/requests` with scope, counts, the permission rules and the 409/422 refusals, sharing the staff side's requests; a few seeded requests for office users.

### Added (owner request 2026-12-13, admin control in the app: tasks; FR-M-135; no schema or contract change)
- The Admin tab has a "Tasks" entry (`task.view`). It opens four lists: waiting for your check first (tasks a staff member marked done), then open, done and cancelled. Each list shows the server's counts (`GET /tasks` `counts`), and the open list puts overdue tasks first, marked with an icon and the word "overdue". Every page is read (`allPages`), and pull to refresh asks again.
- A task's page shows the title, note, who has it (name and staff code), the due date (overdue marked), its status (colour, icon and word), the staff member's note and when they marked it done, and the history. With `task.manage` the office can verify it, send it back with a reason of at least 5 characters, or cancel it. Each action is confirmed first, and the page then shows the server's answer. A refusal (409 `TASK_OPEN`, `TASK_RESOLVED`, `TASK_CANCELLED`, `TASK_CHANGED`; 422 `REASON_REQUIRED`) is said in words, and the task is read again.
- New task (`task.manage`): pick an active field staff member, write what to do, an optional note and an optional due date (today or later, from the app clock). A confirmation names the person before anything is sent. The `clientId` (UUIDv7) is made once when the form opens and is sent again on a retry, so a retry never gives a second task. 422 `TASK_INVALID_ASSIGNEE` and `TASK_DUE_IN_PAST` are said in words. After it is sent, the new task opens.
- Online only like the rest of the Admin tab (ADR-M55, an ADR-M08 exception). `task.view` opens the Admin tab on its own; `Perm.taskView` / `Perm.taskManage` added. The field staff's own tasks (`lib/features/tasks`) are unchanged.
- Tests: `test/flows/admin_tasks_flow_test.dart`, `test/features/admin_tasks_rules_test.dart`. Fake API: stateful `/tasks` office routes.

### Added (owner request 2026-12-13, admin control in the app: GPS gaps; FR-M-134; no schema or contract change)
- The office's route of a staff member's day shows when the GPS was off (or location permission was off) and when nothing came from the phone while on duty. It lists each time span with its length, "still going" for one that is still running, and the day's totals. Before, the office saw only a GPS-off total in minutes on the attendance day. Source: `GET /tracking/gaps` (contract 1.58.0, `location.view` or `attendance.view`). A refused or failed answer never hides the route; the section is simply not shown.
- Tests: `test/flows/admin_live_test.dart`.

### Changed (owner report 2026-12-13: the Me tab looked messy; FR-M-133; no schema or contract change)
- The Me tab now has a profile card (name, role, staff code, duty chip) and headed sections, each with a one-line description: Work & attendance, Money, Notices, Sync & data, Location & battery. These are followed by App (language, theme, all settings, version), Office tools (admins only, opens the Admin tab) and sign-out last. Before, a flat stack of a dozen cards sat in no order of meaning, with one "Settings" row.
- Removed duplicates: the leaderboard was listed twice (its own entry and a row in performance).
- Features place their entry with `MeEntryDef.section`. Design guide §5.1c.
- Tests: `test/flows/me_sections_test.dart`. Golden `09-me` updated.

### Changed (owner report 2026-12-13: no useful duty notification; FR-M-132; no schema or contract change)
- **The on-duty notification says something useful.** It shows when duty began, the GPS state (on with its accuracy, weak, off), when a location last reached the server, and how many items wait to sync. Before, it was one fixed line ("Stops when you end work"). It updates on each change and every minute, in the app's language and digits.
- **It can be seen.** It is on a new "Duty status" channel at default importance without sound, so it sits in the status bar. The old low-importance channel was filed under "Silent" and collapsed on Xiaomi and Samsung, and is removed.
- **Hidden notifications are reported.** If notifications or the channel are turned off while on duty, Today says so, and a tap opens the app's notification settings. Before, the permission was asked once at sign-up and never checked again.
- Unchanged: the notification and tracking exist only on duty (CLAUDE.md §2.6). A super admin, who gives no attendance, is never tracked, and tracking needs the server flag `module.location` (default off on field-api).
- Native: `DutyStatus.kt` (JVM tests `DutyStatusTest.kt`), `updateTrackingStatus`, `areDutyNotificationsShown`, `openNotificationSettings`. Tests: `tracking_watchdog_flow_test.dart`, `tracking_health_ui_test.dart`; device checks in `07-test-plan.md`.

### Fixed (owner report 2026-12-13: admins could not see notices; FR-M-131; no schema or contract change)
- Notices go to field staff by default (field-api `createBroadcast`), and the phone's Notices list holds only the notices addressed to its user, so an office user's list was empty. A sender (`notification.broadcast`: super admin, area manager, branch manager) now sees an "All office notices" card at the top of Notices. It opens the office list (`GET /broadcasts`) with who read each notice.
- The office list reads every page (30 a page, `allPages`) and shows two lines of each notice's text. A notice's page shows the full notice above who read it; before, the office saw only titles and could not read what was sent.
- Tests: `test/flows/admin_more_flow_test.dart`.

### Fixed (owner report 2026-12-13: past attendance days and absent days missing; FR-M-130; no schema or contract change)
- **Every server attendance day was thrown away.** `countedPresent` is a boolean on the wire (contract 1.60.0), but the phone read it as a number. Every day the server sent therefore failed: the sync skipped it silently, and the month fetch rolled back the whole month. The attendance month showed only today's own work-in; past dates showed "no data", and days the office, the ERP or the nightly job marked absent never appeared. The day is now read as a boolean (true is a present day, half of one on a half day; false is none; a number is still accepted). One unreadable day in the month fetch is skipped without dropping the rest.
- The ERP HR day list names `late` and `leave` days (from the app's own attendance) instead of showing the wire word.
- The office already had every employee's month calendar (staff → month); it parsed the boolean correctly and is unchanged.
- Tests: `test/flows/attendance_history_test.dart` (fails on the old reading: "bool is not a subtype of num?"); the fixtures now send `countedPresent` as the server does.

### Fixed (study 2026-12-13: office lists showed only their first page; FR-M-129; no schema or contract change)
- The admin lists of a day's visits (100 per page), promises due today and broken without follow-up, and the inbox (50 per page) now read every page (`allPages`, up to 20 pages). Before, a busy branch saw only the first page with no sign that more existed, and the counts on those screens were too low. Staff lists already read every page; collections show "first page only" with the server's total (FR-M-123).
- Tests: `test/features/admin_ops_rules_test.dart`.

### Fixed (study 2026-12-13: a full resync kept customers that had left my scope; FR-M-128; no schema or contract change)
- After a `410` (the server's change log no longer reaches this phone's cursor), the full snapshot used to only add and update. A customer that left my scope meanwhile missed its delete and stayed on the phone for ever, visible and searchable. Now, once the snapshot is complete, each stored customer it did not send is removed through the usual leaving path (FR-M-124). One with unsent work stays, marked leaving, until that work is sent. The outbox, collections and the media queue are never touched, and a snapshot stopped part-way removes nothing. The ids seen are saved with the snapshot cursor, so a resumed snapshot still sweeps correctly.
- Engine: `SnapshotSweepable` (customers only for now). Fake API: `outOfScope`.
- Tests: `test/flows/resync_sweep_test.dart`.

### Fixed (study 2026-12-13: the reopened promise got no reminder; FR-M-127; no schema or contract change)
- When the server refuses a new promise and the customer's earlier promise is open again (FR-M-125), that earlier promise's 09:00 reminder is set again, worded in the app's language. It had been cancelled when the new promise was saved, so the staff member was never reminded of the date the office still has. Set once (`reminderScheduled`), only for my own promises; a date already past is skipped.
- Tests: `test/flows/promise_refused_test.dart`.

### Changed (field-api 1.86.0, PR 146: atomic refresh-token rotation; FR-M-114 amended; no schema change)
- **`409 REFRESH_RACE` never signs anybody out.** When another refresh of the same token won the rotation (the app and its background part at the same moment), the app reads the winner's tokens back from secure storage and tries the refresh once more; a second race keeps the session and only that request fails. Before, any refresh answered with a 4xx ended the session. The server's 60 s grace for the old token needs nothing on the phone.
- Tests: `test/flows/access_revoked_flow_test.dart` (one race: the retry wins; two races: session kept, no sign-out). The fake API can answer races (`refreshRaces`).

### Fixed (FR-M-125 follow-up: no reminder for a promise the server refused; no schema or contract change)
- After each sync the app cancels the local reminders of promises the server refused (`cancelRefusedPromiseReminders`); a refused promise reminded the staff member of a date the office never had. Cancelling twice is harmless.
- The earlier promise that is open again gets its reminder back: see FR-M-127.
- Tests: `test/flows/promise_refused_test.dart`.

### Fixed (study 2026-12-12: a photo the phone could not store was kept in memory and lost; FR-M-126; no schema or contract change)
- **A photo that cannot be written to the phone is an error the person sees.** When writing the photo file failed (storage full, a storage error) the photo was kept in memory only, without a word. After the app closed it was gone: its upload failed for ever ("file missing"), and a bank deposit waiting for its slip never went, with its cash locked. Now nothing that needs the photo is saved and the person is told: "ছবি ফোনে রাখা যায়নি, তাই কিছুই সেভ হয়নি। ফোনে জায়গা খালি করে আবার চেষ্টা করুন।" (bank deposit, work-in/out selfie). A visit is still saved without its photo and says so (FR-M-112). The in-memory copy remains for the demo build and tests only (`mediaMemoryFallbackProvider`).
- Tests: `test/flows/photo_not_saved_test.dart` (deposit: nothing saved or locked; work-in: nothing saved).

### Fixed (study 2026-12-12: a promise the server refused stayed open on the phone; FR-M-125; no schema or contract change)
- **A refused promise is marked, and what it did on the phone is undone.** It stayed "open" (on Home, in "promised today", on the customer) and the customer's earlier promise stayed "superseded" although the server still had that one open. Now the refused promise is kept and marked "সার্ভার নেয়নি" (`rejected`, in its history and badge; the reason is under Problems), the newest promise it had superseded is open again (when no other promise of the customer is open), and the customer's open-promise date and amount follow it (cleared when there is none). Nothing is deleted.
- The fake API can refuse the mutations of an entity (`refuseEntities`) for tests.
- The promise cycle (broken / follow-up state) is corrected by the customer's next pull.
- Tests: `test/flows/promise_refused_test.dart`.

### Fixed (study 2026-12-12: one unreadable record stopped every sync; customers that left stayed for ever; FR-M-124; no schema or contract change)
- **One record the phone cannot read no longer stops the sync.** A pull or first-download page was read in one go: a change with a missing id, a flag that is not true/false or a target without its date failed the whole page, every time, at the same place ("সিঙ্ক হয়নি, আবার চেষ্টা"; a first download could not finish). Such a change is left out and counted (`unreadableChanges`); the rest of the page is stored. A push answer with one unreadable item no longer fails the batch the server already applied (it was sent again on every run): that one item stays queued, the others keep their answers.
- **Customers that left my scope are removed once my work about them is sent.** A customer reassigned while this phone still had unsent work naming it was kept (right) and marked "leaving", but the removal never came back: hidden from the list, it stayed in totals, search and direct links for ever. After each good sync the phone removes such customers once nothing unsent names them (`finishLeavingCustomers`). The outbox is never touched.
- Tests: `test/features/sync_bootstrap_test.dart` (unreadable change, flag, target, push result), `test/flows/customer_leaving_test.dart`.

### Fixed (study 2026-12-12: Admin → Collections showed the first 50 as the day's total; FR-M-123; no schema or contract change)
- **The total is the server's.** The collections review asks for one page (50) and summed only those rows, shown as the day's total: a branch with more than 50 collections a day saw a smaller figure than the dashboard. It now shows the server's `totals` of the whole query ("প্রথম 50টি দেখানো · মোট ৳…"), and when there are more rows than the page, says "ফোনে প্রথম 50টি দেখানো হচ্ছে। পুরো তালিকা অ্যাডমিন ওয়েবে দেখুন।". A list without totals (conflicts) keeps the page's own sum.
- The fake API pages the list and sends `totals` like the server.
- Tests: `test/flows/admin_ops_flow_test.dart` (more than a page: the server's total and the note).
- ☐ Other admin lists (inbox, promises, deposits, visits, staff drill-downs) still show their first page without a note.

### Fixed (study 2026-12-12: admin decisions with no feedback, rows that stayed decidable, hub counts that never moved; FR-M-122; no schema or contract change)
- **Every admin decision shows its wait.** Approve / reject (leave, pins, tags, addresses, phones), activate / deactivate, unbind, inbox snooze / handled and the collection decisions now cover the screen with "পাঠানো হচ্ছে…" until the server answers; nothing can be tapped twice. "Reset password" does the same: a second tap used to make a second password, and the one shown first was already invalid. The one-time password dialog closes only with its button, not with a tap beside it.
- **A decided row says so.** After an approve or reject the row shows "অনুমোদিত" / "বাতিল" instead of its buttons. The list is asked again, but its first answer was the cached one from before, so the row stood there with live buttons for seconds and a second tap met "already decided".
- **Hub counts follow the decisions.** Every successful decision refreshes the hub's counts (approvals, inbox, collections); they used to stay until a pull-to-refresh.
- Tests: `test/flows/admin_ops_flow_test.dart` (a decided row never offers its buttons again); all admin flows pass.

### Fixed (study 2026-12-12: "N new customers" opened every customer; a customer not on the phone was a dead end; FR-M-121; no schema or contract change)
- **"নতুন দায়িত্ব: N" opens exactly those N.** The Home line and the `customer.assigned` notice opened the list of every customer assigned to me (hundreds, sorted by days overdue, nothing to tell the new ones apart), and left the Customers tab on "Mine". They open a new screen (`/customers-new`, `NewAssignmentsScreen`) with the newly assigned customers, newest first, each with when it was assigned. `/customers-mine` stays for notices of older builds.
- **A customer that is not on the phone** (a notice tapped before the sync brought it, or no longer mine) showed "কোনো গ্রাহক মেলেনি" with nothing to do. The page now says "এই গ্রাহক এই ফোনে নেই" with "এখনই আনুন" (fetch from the server, online), and says when there is no internet or the customer is no longer in the list. Once fetched, the customer's page opens by itself. The error page has a back button too.
- Tests: `test/flows/new_assignments_screen_test.dart`.

### Fixed (study 2026-12-12: counts that disagreed with their lists; FR-M-120; no schema or contract change)
- **Sync centre: a refused item is a problem, not "waiting".** "আপলোডের অপেক্ষায়" counted refused items too, and listed them again under Problems: one refused visit read "1 waiting" and "1 problem", and the screen never said "nothing waiting", while Home said 0 waiting. The waiting counts and their lists now hold only what is still to be sent (held, pending, sending); refused items are under Problems only, as on Home.
- **A task marked done offline leaves the open count at once.** Its chip already said "sent to the office", but it stayed in the Me badge and the Home card and could show the red "task overdue" banner until the network came back. A queued "done" now counts as sent (`openTasksOf`, `StaffTask.isOverdue`).
- Tests: `test/core/sync_discard_test.dart` (refused = problem only), `test/flows/tasks_flow_test.dart` (done offline).

### Fixed (study 2026-12-12: an old GPS position used as a fresh one, the wrong message at attendance, storage that only grew; FR-M-119; no schema or contract change)
- **No more old positions.** When no GPS fix came in time (indoors, a cheap phone), the phone's last known position was used however old it was: a visit, a collection or a work-in could be stored where the phone was hours before, shown as "GPS accurate", or warn "far from the pin" for nothing. It is used now only when it is at most 2 minutes old (`isRecentFix`); otherwise the action says there is no location, as for any timeout.
- **Attendance says why there is no location and offers the step.** Work-in, breaks and work-out said "GPS চালু করে আবার চেষ্টা করুন" for every cause, with nothing to tap, also when the location permission had been taken away or the phone simply had no fix indoors (a break then could not be ended inside). They now show the same dialog as a visit or a collection: turn GPS on (one tap), give the permission (opens the app's settings when it was blocked), or try again.
- **Old data is cleaned up once a day** after a good sync: outbox rows sent more than 7 days ago and the files of photos the server confirmed more than 7 days ago (docs/06 §2; both clean-ups existed but were never called). Nothing unsent, refused, held or discarded is touched.
- Tests: `test/core/action_location_test.dart` (fix age), `test/core/sync_stale_sending_test.dart` (purge keeps everything unsent).

### Added (FR-M-116 completed: deposits and the notice for payments that no longer count; contract 1.82.0; no schema change)
- **A deposit says what of it no longer counts.** Under a deposit (Deposit screen, both lists) a line "এর মধ্যে ৳… (Nটি আদায়) আর হিসাবে ধরা হয় না" when collections it handed in were later voided, refunded or removed in the ERP (`depositNotCountedLine`, `depositNotCountedProvider`, from the collections on the phone, offline). The deposit itself is unchanged: it records what was handed over (server rule OD-41).
- **The notice "ERP থেকে পেমেন্ট বাদ দেওয়া হয়েছে"** (`collection.reversed`) and "আদায় বাতিল" (`collection.voided`) pull at once, so the phone marks the payment and leaves it out of the totals; a tap opens that payment's receipt, which says why it no longer counts (the receipt route also takes the server's id).
- Tests: `test/flows/not_counted_collection_test.dart` (deposit line after a removal, deposit unchanged; notice route).

### Fixed (privacy, coordinator approval 2026-12-12: location tracking stops by itself after the shift; FR-M-118, CLAUDE.md §2.6; no schema or contract change)
- **The stop time comes from the day tracking started.** "Stop 3 hours after the shift ends" was computed from today's date each time it was checked. With a shift ending at 21:00 the limit is 00:00; read again after midnight it moved to the next day, so it never came, and a phone kept tracking all night when the staff member forgot "কাজ শেষ". `trackingStopAt(day, shiftEnd)` now uses the business date tracking started on.
- **The Android service stops itself, also with the app closed.** The limit was only in the app: swiped away, the native service ran until the app was opened again, and a reboot or a wake push started it again. The app now gives the service its stop time when it starts it (`stopAtMs`, kept in the duty flag file). The service checks it every 10 s and stops for good (no "stopped while on duty" event, its notification goes); after the stop time the duty flag is removed, so a reboot, an app update or a `tracking.wake` push does not start tracking. A flag written by an older build ("1") has no limit, as before, until the app next starts tracking.
- Tests: `test/features/location_rules_test.dart` (stop time, 21:00 case), Kotlin `TrackingStatesTest` (`stopAtOf`, `pastStop`; run by CI with the APK build).

### Fixed (owner decision 2026-12-12, display only: "pending in ERP" and cash in hand after a push; FR-M-117, field-api contract 1.83.0; no schema change)
- **"ERP তে অপেক্ষমাণ" goes down.** A customer's pending figure is now the server's `pendingFieldPoisha` plus this phone's collections for that customer that are not sent yet (and count). It used to be the larger of the server's figure and the stored one, so it never went down: money posted in the ERP, refused or deleted stayed "pending" for ever, grew with every collection, and kept the customer under "এই মাসে দিয়েছে" (and out of "এই মাসে দেয়নি") in every later month. A collection the server refuses leaves the figure at once.
- **Cash in hand right after a push.** `POST /sync/push` now answers with the caller's cash position (1.83.0) and the phone takes it right after it marks the batch sent. Before, only a pull carried the figure: a push that went through and a pull that failed left money counted twice or not at all (after a deposit the cash "came back", and a second deposit was then refused and stayed in Problems). An older server sends no `cash`; then the figure waits for the pull as before.
- Nothing stored or sent as money changes; the figures stay labelled as field estimates, never official.
- Tests: `test/flows/pending_erp_cash_test.dart` (pending = server + unsent, down to 0 after posting; cash from the push when the pull fails; older server). `returned_visible_test` now expects the unsent collection in the pending figure (the rule changed on purpose).

### Changed (FR-M-112 completed: a visit's photos reach the visit; field-api contract 1.83.0)
- **A visit's photos are linked on the server.** Once they are uploaded the app sends a `visit_photo` mutation (`{visitClientId, photoMediaIds}`, after the visit itself; id made once; told again about the same photos it queues nothing). In the build before this one the ids were only kept on the visit row.
- **Links left behind go up on app open** (`resendVisitPhotoLinks`): a link an older build sent as a `visit` update and the server refused is put back in the queue once, with the same mutation id (1.83.0 accepts that shape); a visit whose photos are on the server but has no link gets one. Nothing is deleted; a link refused again stays in Problems. A link the user deleted by hand is sent as a new `visit_photo`.
- The sync centre names both kinds "ভিজিটের ছবি"; the explanation is shown only on a refused one.
- The fake API takes `visit_photo` and the old shape like the server.
- Tests: `test/flows/visit_photo_flow_test.dart` (visit then link, idempotent; old refused link accepted with its own id; missing link queued; only once).

### Fixed (owner report 2026-12-12: a payment deleted by the office stayed in the app's accounts and showed nothing; FR-M-116, field-api contract 1.82.0 (file pinned at 1.84.0); schema 29)
- **Cause on the phone.** The app decided "does this collection count" from its status alone. A payment the office removed in the ERP after posting keeps the status `posted`, so it stayed in "আজ আদায়" and Today's Work and looked like any posted payment; a refund (`resolved_refund`) was counted too.
- **One rule.** `countsAsMoney` (collections domain): the server's `notCountedReason` wins (`withdrawn`, `voided`, `refunded`, `reversed_in_erp`); without one (an older server, a row not pulled yet) the status decides as before, now with `resolved_refund` among the statuses that never count. `Collection.counted`, `notCountedReason`, `erpReversed` and `erpReversedAt` are read on pull and kept on the collection (`collections.not_counted_reason`, `erp_reversed_at`, schema 29, both nullable; migration test from 28 and through the chain). A server without `counted` still marks a removed payment through `erpReversed`.
- **Out of the totals, never out of the phone.** Collected today (Home, the Deposit screen's figures of the day) and Today's Work leave such a collection out. The record itself is unchanged and stays listed on the customer.
- **Marked with its reason.** On the customer's history the amount is struck through and the badge says why: "আপনি মুছেছেন", "অফিস বাতিল করেছে", "ফেরত দেওয়া হয়েছে" (`statusRefunded`), "ERP থেকে বাদ দেওয়া হয়েছে" (`statusReversedInErp`). Its receipt screen says the same above the receipt, with "এই পেমেন্ট আর কোনো হিসাবে ধরা হয় না… রেকর্ডটি রাখা আছে।" (`collectionNotCountedNote`). A colleague's payment that no longer counts is shown the way a voided one is.
- **If the office puts it back**, the next pull clears the reason and it counts again.
- Cash in hand and "pending in ERP" are the server's figures (plus what the phone has not sent), so they follow the server's 1.82.0 rule by themselves; a deposit that already handed such a collection in is not changed (server rule OD-41).
- ☐ Not in this change: the marked lines and "of which … no longer counts" on a deposit's detail (`notCountedPoisha`), and a route for the `collection.reversed` notification (it is shown like any other notice today).
- Tests: `test/flows/not_counted_collection_test.dart` (the rule; removed in the ERP: kept, marked, out of the totals, counted again when restored; refund and office void; older server), migration 28 → 29.

### Fixed (study 2026-12-12: things that could stay "waiting" or interrupt work on a weak line; FR-M-114; no schema or contract change)
- **A bank deposit no longer stays "waiting" for ever after its slip was uploaded.** The photo queue told a photo's owner (the held deposit, a held request, a pin proposal) only after every other photo of that run had been tried. If the app was closed in between, or one owner's hook failed, the slip was `confirmed` and never picked up again, so the deposit stayed `held`, its collections locked and the cash in hand unchanged, with nothing to tap. Now the owner is told right after its own photo is confirmed, one owner's problem cannot stop the others, and on app open / back in front (`MediaService.recover`) every owner that still waits although its photos are on the server is released (held mutations and `waiting_photo` pin proposals; the hooks do nothing when called again).
- **Weak mobile data no longer throws the staff member out to the password screen.** When the 15-minute access token ran out and the refresh call got no answer (no network, a timeout, a 5xx, 429), the app treated it as "session over" and showed the password login in the middle of work. Only a refresh the server refuses ends the session now (`RefreshUnavailable`); otherwise the one request fails and the session stays.
- **Work saved while a sync is running goes up even if that sync fails.** A save during a run only asked for "one more run"; when the run failed (a pull page timed out, a 5xx), that request was dropped and the item waited for some later sync although the server could be reached. The engine now sends what is due once before it reports the failure (not when the phone is offline).
- **One feature's bookkeeping cannot undo a whole batch.** An exception in a feature's `onResult` rolled back the answers of all items of the batch, so they were sent again on every run. It is caught and logged; the outbox rows keep their answers.
- **A refused deposit has no "Retry" in its detail sheet** (it was reachable there although the Problems card deliberately has none, FR-M-059), and `retryFailed` never re-queues a deposit: its collections are back in hand and the cash has changed, so the staff member deposits again.
- Tests: deposit released by `recover` after an interrupted run, idempotent (`deposit_flow_test`); refused deposit not re-sent; refresh without an answer keeps the session (`access_revoked_flow_test`); late work after a failed pull (`sync_stale_sending_test`). The fake API can fail the next N pulls (`pullsFail`).

### Fixed (study 2026-12-12: a slow customer list, numbers typed with +880, a Navigate button that did nothing; FR-M-115; schema 28, no contract change)
- **The customer list is read through indexes (schema 28).** The list counts each customer's open invoices with four sub-selects on `plans`, and a pulled customer's ERP payments are replaced by customer id, but neither table had an index on `customer_id`: each one read the whole table. With 3,000 customers and 4,500 invoices one read of the list took 1.9 s instead of 0.01 s (measured in SQLite on a server; a cheap phone is slower), and it runs again after every sync page, saved visit and collection, so Home, the customer list, the map and the collect picker changed seconds late. New indexes `idx_plans_customer` and `idx_erp_payments_customer`; no row is touched. Migration test from 27 (and through the chain from every older schema).
- **Search finds a number typed with the country code.** `+880 1712-345678` and `8801712345678` (how a call log or WhatsApp shows it) said "no customer": numbers are stored as `01…`. The query is also tried as `01…` (`localMobileOf`).
- **Navigate always does something.** On a phone with no maps app the `geo:` link throws instead of answering "not opened", so the web fallback never ran and the button did nothing, with no message. Both are tried now, and when neither opens the screen says "ম্যাপ খোলা যায়নি…" (`navigateFailed`) on the customer page and the map.
- Tests: `test/core/migration_test.dart` (27 → 28, the index is used by the query plan), `test/features/customer_search_test.dart` (+880 forms).

### Fixed (study 2026-12-12: the Deposit screen showed the old cash again after a deposit was sent; FR-M-049, FR-M-059; no schema or contract change)
- **Cause.** The headline on the Deposit screen is the server's figure plus what this phone has not sent yet, but the server's figure was read only when the screen opened. Deposit ৳8,200: the unsent deposit made the headline ৳0; once it was sent, "not sent" was 0 again and the old server figure, ৳8,200, was back on the screen with the old list, while Home and the deposit sheet said ৳0. It stayed until the screen was pulled down or reopened. (The mirror case: a cash collection queued when the screen opened made the headline drop by its amount when it was sent.)
- **Fix.** The screen asks the server's list again, without the loading state, whenever the phone's cash figure moves (a collection or a deposit saved, sent or answered, a new server figure from a pull). When the server cannot be asked, the old list is dropped and the phone's own figure stands, the same one Home shows.
- A collection listed from this phone (not in the server's list yet) reloads the screen after "edit" or "withdraw" like the others; it did nothing before.
- Tests: `test/flows/cash_in_hand_offline_test.dart` (a deposit of everything: ৳0 when saved and still ৳0 after it was sent).

### Fixed (study 2026-12-12: "today" did not change at midnight while the app stayed open; FR-M-113; no schema or contract change)
- **Cause.** Every "today" was read once (`clock.businessDate()` when a provider was built) and nothing ever asked again. An app left in memory overnight showed, the next morning: yesterday's date on Home, yesterday's money under "আজ আদায়" (and not today's collections), "no target", yesterday's promises under "আজ", the one-payment-per-invoice-per-day warning for the wrong day, yesterday's deposits as "আজ জমা", and attendance still "ডিউটিতে" from yesterday with no "কাজ শুরু" button. Stored data was right; only what was shown was wrong, until the app was closed.
- **Fix.** New `businessDateProvider` (core): today's Dhaka date as a value that changes. The app checks it every 30 s, when it comes back to the front and after every sync (the server may correct the clock); listeners are told only when the date really changed. `todayProvider`, today's collections and totals (`watchToday(date)`), today's deposits, receipts left, promises due today, today's promise and visit counts, tasks, the attendance day (`todayAttendanceProvider`, events and the server day), recent attendance days, the month views and the customer page's invoice summary all watch it.
- **A new day syncs once** (reason `new-day`): due lists, the target and attendance are per day on the server.
- Tests: `test/flows/midnight_rollover_test.dart` (the date changes exactly at Dhaka midnight = 18:00 UTC and tells listeners once; collected today and attendance start again, yesterday's rows stay stored).

### Fixed (study 2026-12-12: Admin → Approvals on a slow line, and failed decisions nobody saw; FR-M-099; no schema or contract change)
- **Approvals no longer show error boxes while loading.** With nothing cached (first open, after a branch change or a sign-in), each part (leave, pins, tags, addresses, phones) read a failure that was not there yet and threw, so it showed Flutter's error box until its answer came. That state is now what it is: loading, with a spinner.
- **A decision that failed is said in a dialog.** Void and conflict decisions on a collection, snooze and "mark handled" are sent from a bottom sheet that stays open when they fail; the message was a snack bar drawn by the page under the sheet, so nothing seemed to happen. `runDecision` now shows the reason in a dialog over the sheet ("ঠিক আছে" closes it, the sheet stays for the retry); success is still a snack bar.
- **A failed action no longer says "could not load".** An action refused without a known rule, or failed for an unknown reason, says "করা যায়নি। কিছুই বদলায়নি; আবার চেষ্টা করুন।" (`adminActionFailed`).
- Tests: `test/flows/admin_ops_flow_test.dart` (approvals with a slow answer: spinner, no exception, then the rows; a failed conflict decision shows the dialog and the retry keeps its Idempotency-Key).

### Fixed (owner report 2026-12-12: three visits "not accepted" by the server; FR-M-112; contract re-pinned to 1.81.0, no schema change)
- **Cause.** A visit with a photo queued a second `visit` mutation once the photo was on the server (`op: update`, `{clientId, photoMediaIds}`) to link the photo. field-api reads every `visit` mutation as a new visit (`VisitCreate`: customerId, checkInAt, outcome, geo), so that one always came back `VALIDATION_FAILED` and stood in Problems as a refused "ভিজিট". The visit itself had been accepted; only the photo link was refused. The fake API accepted any `visit` item, so no test saw it.
- **Fix.** The app no longer sends that mutation (`linkVisitPhotos` only keeps the server media ids on the visit row, `visits.photo_media_client_ids_json`). The photo is on the server; the link goes up once field-api has a mutation for it (asked for: `visit_photo {visitClientId, photoMediaIds}`). ☐ field-api.
- **Items already refused** are named "ভিজিটের ছবি" (not "ভিজিট") in the sync centre, and their detail sheet says the visit is on the server and that deleting the item changes nothing about the visit (`syncEntityVisitPhoto`, `syncVisitPhotoNote`).
- **Saving a visit can no longer hang or lose the note.** The note is saved in the same local transaction as the visit (it was saved after the photo, so a photo error dropped it). A photo the phone cannot read or store no longer leaves the Save button spinning for ever: the visit is saved and the message says "ভিজিট সংরক্ষিত, কিন্তু ছবি রাখা যায়নি" (`visitSavedNoPhoto`); any other save error gives the button back with "কিছু একটা ভুল হয়েছে".
- **Contract file re-pinned** to field-api main 615ff6d (1.81.0). It still said 1.70.0 although the app already uses calls up to 1.81.0 (`VisitGeoUnavailableReason.off_duty` among them).
- **Fake API** refuses a `visit` mutation without VisitCreate's required fields, like the server.
- Tests: `test/flows/visit_photo_flow_test.dart` (one visit mutation and nothing refused after the photo upload, ids kept on the row, note in the same save, unreadable photo, the old update shape is refused and recognised).

### Added (owner request 2026-12-12: sync centre details and manual delete; FR-M-111, ADR-M62; no schema or contract change)
- Sync centre: each type under "আপলোডের অপেক্ষায়" opens the list of its items (customer, saved time, status in words); each item and each Problems card opens a detail sheet with status, customer, saved at, tries, next try, last problem, what it waits for, kind of change, work ID and every saved field (money via `Fmt.money`, times in Dhaka), plus "সব বিস্তারিত কপি করুন". `OutboxReader.watchUnsentRows` / `byIds`; `flattenPayload` (unit-tested).
- A refused (failed) item that is not money can be deleted after a confirm ("মুছুন" on its card and in its sheet). `SyncEngine.discardFailed` sets the row to `discarded` (never sent, not counted, does not hold a dependent back, kept on the phone); money (`collection`, `deposit`, `cash_closing`) and items still waiting cannot be deleted. The customer tombstone also treats `discarded` like `done`. Strings `syncDetail*`, `syncState*`, `syncDiscard*`, `syncTapForDetail` (bn + en). Tests: `test/core/sync_discard_test.dart`.

### Fixed (owner report 2026-12-12: work saved before the API moved stayed "waiting to upload"; FR-M-003; no schema or contract change)
- The sync engine marks a batch `sending` while the request is out. If the app was closed, killed by Android or updated in that moment, the rows stayed `sending` and were never picked up again (only `pending` is sent), while the screens still counted them as unsent. Every run now first puts such stale `sending` rows back to `pending` (same mutation id, so a repeat is deduped by the server; CLAUDE.md §2.2). A push that fails with anything other than an API error (an answer the phone cannot read) also returns its rows to `pending` with backoff instead of leaving them `sending`. Test: `test/core/sync_stale_sending_test.dart`.
- One task no longer waits for another for ever (owner 2026-12-12): an item waits for a dependency only while that dependency is still to be sent (held, pending, sending). A refused (failed) dependency no longer holds it: it goes up and the server answers for it on its own (a refusal shows in Problems, nothing is dropped). The next batch is now chosen from every due item instead of the oldest 200, so a long run of waiting items cannot keep later, independent work back.

### Changed (owner 2026-12-11: the live field-api moved; ADR-M16 config only, no code, schema or contract change)
- `config/live.env` `API_BASE_URL` → `https://field-api-one.vercel.app/api/v1` (the old `howlader-apps-api.vercel.app` deployment is disabled, so APKs built before this cannot reach the server). Installing the new APK over the old one keeps every unsynced item (outbox, collections, media queue) and sends it to the new address. README updated.

### Added (owner request 2026-12-09: every visit says where the staff member was; FR-M-108, master FR-VIS-007, field-api contract 1.81.0; no schema change)
- Recording: the visit screen takes a GPS fix only on duty (a break only when `location.trackDuringBreak` is on; users without attendance as before). Off duty it takes none, shows "ডিউটিতে নেই: লোকেশন নেওয়া হচ্ছে না, ভিজিট সেভ হবে" and saves with `geo: null`, `geoUnavailableReason: off_duty` — never held back by `tracking.requireLocationForActions` (ADR-M61). On duty the payload carries `lat`, `lng`, `accuracyM`, `mock`, `fixAt` as before. Rule `visitMayTakeFix` (unit-tested).
- Admin tab → **ভিজিট** (`/admin/visits`, `visit.view`, online only like every admin screen): a day's visits with day arrows, each "customer · staff · time · দূরত্ব X মি" or why there is no location (off duty / none / fake GPS), colour + icon + text. A visit opens a sheet with a 200 dp map snippet (visit point coloured by verdict, customer pin hollow, dashed line), accuracy and fix time, "কাস্টমার" and "ম্যাপে রুট দেখুন" (route of that day, `location.history.view`). The live staff sheet gains "আজকের ভিজিট" (that person's visits).
- `FieldApi.listVisits` (GET /visits, contract 1.81.0 `customerPin`, `geo.fixAt`, `geoUnavailableReason`); `AdminVisit` reads it and works the distance out only for an older server that sent none. Fake admin answers `GET /visits`.
- Strings: `adminVisits*`, `adminVisit*`, `adminStaffVisitsToday`, `visitOffDutyNoGps` (bn + en). Tests: `test/flows/admin_visits_test.dart` (rules, off-duty and on-duty payloads through the screen, list, sheet → route, one staff, no permission).

### Changed (owner request 2026-12-09: Home v3 — deposit, scroll targets, promises, compact overview; FR-M-106, ADR-M59; no schema change, no contract change)
- **Deposit (A):** new "জমা" shortcut (cash feature `quickActions`, id `deposit`, `savings` icon, green) opens the Deposit screen `/cash/deposit` (`DepositScreen`, from the old cash-in-hand screen): cash in hand (this phone's figure, server list when online) with the limit bar, today's cash / mobile collected and deposited today (tabular, never wrapping), "জমা দিন" (opens the deposit sheet; `cash.deposit.record`), deposits pending in ERP and those posted, then the collections in hand with change / delete as before. The "হাতে নগদ" shortcut and the separate screen are gone; `/cash/in-hand` redirects to `/cash/deposit`; the cash-limit banner and Me's cash card lead there. `todayDepositedProvider` / `depositedTodayPoisha` moved into the cash feature (re-exported for Home). Money stays poisha, formatted by `core/format`.
- **Scroll targets (B):** a work count or "N more" now lands the picked section's header right under the pinned filter bar. The header is measured after the frame that built it (`RenderAbstractViewport.getOffsetToReveal` minus the filter bar), corrected once after the scroll, and a tail space under a short list lets any section come up (before, "Promised today" stopped inside the cards above because a short list could not scroll that far).
- **Promises (C):** the broken-promise card with its follow-up buttons left Home (`BrokenPromisesCard` removed). The four work counts (promised, due, overdue, broken) are one row of their own and keep filter + scroll; the Promise shortcut keeps its badge and opens the Promise screen, which now has a "নতুন প্রতিশ্রুতি" button (customer picker `/promises/new`, then the promise sheet; a broken customer's new promise is its follow-up) and "নতুন প্রতিশ্রুতি (ফলো-আপ)" on every broken row.
- **ERP age (D):** "ERP আপডেট … আগে" sits on the date line under the greeting (wraps under the date only when both do not fit).
- **Overview (E):** Collected today and Attendance are two equal compact tabs (title, key figure, "বিস্তারিত দেখুন ▾"). One opens its panel full width under both; the open tab is filled (primary container, primary outline, "লুকান ▴") and the panel shares its outline; a second tap closes it. Collected: target and bar, cash / mobile / deposited / in hand two by two, visits, "জমা পাতা খুলুন". Attendance (`DutyGlance`, `DutyDetails`, `DutyOfficeOverStrip` replace `DutyCard`): office time, attendance (late / on time under the label), break, work end, overtime; times in tabular figures on one line (they shrink rather than wrap at 1.3). Shortcuts now come before the alerts: on a 360 × 800 phone two grid rows show without scrolling.
- Strings: `quickDeposit`, `depositScreenTitle`, `depositNow`, `depositPendingTitle`, `depositPostedTitle`, `todayDepositedShort`, `homeViewDetails`, `homeOpenDeposit`, `homeOpenAttendance`, `dutyGlanceEnded`, `dutyGlanceNotStarted`, `promiseNewAction`, `promisePickCustomer` (bn + en).
- Tests: `test/flows/home_v2_test.dart` (each work count and "N more" land on their header at 360 × 780; six shortcuts above the fold at 360 × 800; overview tabs bn / en, light / dark, 1.0 / 1.3), `promise_cycles_flow_test.dart`, `promise_follow_up_test.dart`, `attendance_required_test.dart`, `cash_in_hand*_test.dart`, `home_collected_test.dart`; home, today, promise-screen and home-bad-tags goldens regenerated deliberately; new goldens `home/home-*-collected-open`, `home/home-*-attendance-open`, `home/deposit-*`. The four work-count labels shrink just enough that a word never breaks inside itself at 1.3; on the Deposit screen the "left of …" note moved under the receipt number (it overflowed the tile at 1.3).
### Changed (owner request 2026-12-09: the month on the attendance screen, no rule texts; FR-M-107, master FR-ATT-019, field-api contract 1.80.0; no schema change)
- Attendance screen: the duty header with the start-work / break / end-work buttons stays on top; the recent-days list under it is replaced by the month: previous / next by arrows or a sideways swipe (one month ahead at most), the late summary and present days, and every date of the month with its mark (present, late, half day, absent, leave, holiday, weekly off, on duty, on break, work done, not started, no data), late by, and in / out / break (with the number of breaks when more than one), and the server's marks (break over the limit, overtime / work on a day off, FR-M-051). Times never wrap (fixed columns that scale down at font scale 1.3). Dates still to come are muted and show the kind the server sends (`upcoming`, contract 1.80.0: weekly off, holiday, approved leave).
- Removed: the late rule text ("১৫ মিনিট পর্যন্ত late নয় · …") from the attendance screen (`LateSummaryCard.showRule`, false there; My performance keeps it). The separate My month screen is gone: `/attendance/month?month=&day=` now opens the attendance screen on that month (notification deep links, My performance card).
- Offline: the month's days stay in `attendance_day`, the summary, rules and upcoming kinds in `kv_settings` `attendance.month.YYYY-MM`; a failed fetch shows "অফলাইন — শেষ আপডেট <time>" (or "অফলাইন — এই মাস এখনো আনা হয়নি"). A pull on the screen syncs and fetches the month again.
- The `attendance_day` pull now fills `breaks_json` from the server's `breaks` (the column existed, was never filled). Fake API answers `today` / `upcoming` (Fridays off, holiday list).
- Strings: `attMark*`, `attMonthToday`, `attColIn` / `attColOut` / `attColBreak`, `attBreakCount`, `attMonthStale`, `attMonthNotFetched`, `attDayFutureLabel` (bn + en). Tests: `test/features/attendance_month_test.dart` (dates, Dhaka midnight, marks, upcoming parsing), `test/flows/attendance_month_view_test.dart` (bn light / en dark, 360 dp at font scale 1.3 with one-line times, muted future dates, arrows and swipe, offline cache); existing late / override / performance tests now open the attendance screen and check that the rule text is gone.

### Security (owner question 2026-12-09: can a deactivated user still collect money? FR-M-110, master FR-AUTH-011, field-api contract 1.79.0, ADR-M60; no schema change)
- 401 `ACCOUNT_DISABLED` / `DEVICE_REVOKED` (any call or refresh): no refresh attempt; the session ends at once (login screen, so no new collection or action can start), the reason is kept in secure storage (`access_revoked`) and shown as a red banner after a restart; access/refresh and tracking tokens are dropped, the native location service and push stop. Nothing unsynced is deleted (outbox, collections, media queue, buffered points); the user record and PIN stay, so only the same user signs in again, and the queue is sent once after the office re-enables the account or approves the phone.
- Login with the right password of a deactivated account shows "account turned off by the office" instead of "wrong password" (`LoginError.accountDisabled`).
- Strings `loginAccountDisabled`, `loginDeviceRevoked` (bn + en). Fake API: `accessRevokedCode`. Tests: `test/flows/access_revoked_flow_test.dart` (both codes, restart, re-activation sends once, revoked refresh, banner bn/en).

### Changed (owner request 2026-12-09: invoice lines on the receipt, Done goes to the customer; FR-M-105; schema 27; no contract change)
- Receipt (success screen, receipt screen, and so the shared image and the PDF, which are pictures of the same card): under the collector, for the invoice the money was taken for, "ইনভয়েস" (number), "মোট বিল" (the invoice's total payable), "আজকের পরিশোধ" (this payment) and "এই পরিশোধের পর বাকি", with "মাঠের হিসাব · ERP তে আপডেট হলে চূড়ান্ত" under it. Never an official balance (CLAUDE.md §2.4).
- Taken at save time by `RecordCollection` from the local `plans` row: total = `total_payable_poisha`; due before = `outstanding_poisha` minus my other collections on that invoice the ERP does not have yet (`queued`, `received`, `posting`; `invoiceDueBefore`); due after = due before minus the amount, never below 0 (`invoiceRemainingAfter`, computed when shown, so a later amount change in cash in hand moves it). No invoice chosen, or a collection saved before this version / pulled from the server: no invoice lines.
- Schema 27: `collections.plan_invoice_no`, `plan_total_poisha`, `plan_due_before_poisha` (nullable, added only when missing; nothing unsynced touched).
- Done on the success screen now opens the customer's page: when the collection started there it pops back to it (no second copy), otherwise (customer picker, map, Today) the receipt is replaced by the customer page and Android back goes where the collection started (`returnToCustomer`).
- Fixed: the receipt's "waiting to post in ERP" chip could overflow on a narrow card or with large text (now wraps).
- Strings `receiptInvoice`, `receiptInvoiceTotal`, `receiptPaidToday`, `receiptRemainingAfter`, `receiptRemainingNote` (bn + en). Tests: `test/features/receipt_invoice_test.dart` (rules), `test/flows/receipt_invoice_flow_test.dart` (save-time snapshot, receipt lines bn/en, Done from the customer page and from the picker with Android back), migration test from schema 26.

### Added (owner report 2026-12-09: customers assigned in admin-web were silent on the phone; FR-M-104, master FR-ASG-006, field-api contract 1.78.0; no schema change)
- Push `customer.assigned` (`count`, `customerIds` = first 20): handled by the customers feature (`PushMessageDef`): it pulls at once (also covered by the data-only `sync` push field-api now sends, `reason: assignment`), and a tap opens the customer when `count` is 1, else my customers (`/customers-mine`, the list with the "Mine" filter set; `CustomerListScreen.initialFilter`). The visible text is the server's (bn / en by the user's language).
- Home line "নতুন দায়িত্ব (গত ৭ দিনে): N জন কাস্টমার" (customers extension point `todayCards`, `order: 8`, not an alert so it sits after the quick actions and never pushes the other cards down). One `InfoBanner` row; hidden at zero; tap opens the customer (1) or the list. It lists customers assigned to me in the last 7 days and still mine.
- How "assigned lately" is known: the customer payload has no assignment date, so the customer pull handler notes the time under `kv_settings` key `assigned_to_me/<customerId>` when a pulled customer's assignee becomes `my_user_id` and was not before (also a customer row first seen after the first download). The first download is skipped (`sync_state.bootstrap_done`). No schema change. Time = device clock at pull; the 7-day window needs no precision.
- Strings: `todayNewAssigned` (bn + en). Tests: `test/features/new_assignments_test.dart` (rules, bootstrap guard, tap routes, widget bn / en, light / dark, font scale 1.3, hidden at zero).

### Fixed (owner report 2026-12-09: attendance did not sync at once, and work did not upload at check-out; FR-M-103; no schema change)
- Every attendance event (work in, break start / end, work out) now clears the backoff of queued `pending` outbox items (`syncNow`) instead of a plain `kick`, and uploads every queued photo (not only this event's selfie), then links them. Before, work that failed offline in the field sat in backoff (up to 15 min) and an attendance event did not move it.
- After work out a non-blocking snack says "সব কাজ আপলোড হয়েছে" when nothing is left (outbox + photos), else "N টি কাজ এখনো বাকি — নেট পেলে নিজে থেকে যাবে" with "আবার চেষ্টা" (uploads again, then says the new result). Check-out never waits for the network. Strings `attendanceUploadedAll`, `attendanceUploadLeft`, `attendanceUploadRetry` (bn + en).
- Network back (existing connectivity listener in `app.dart`) now uses `syncNow` too, so queued work goes at once.
- Unchanged: `failed` items (money included) are never retried or deleted by this; only `pending` ones lose their backoff.
- Tests: `test/flows/attendance_flush_test.dart`.

### Changed (owner request 2026-12-09: invoice dates, next installment and missed ones on the invoice card; FR-M-103; no schema change, no contract change)
- Customer page, invoices card: each invoice shows, without opening it, "ইনভয়েস <date> · মেয়াদ শেষ <date>" (invoice date = sale date, else the first installment date; expiry = final due date; a credit sale keeps "Pay by", a cash sale shows the invoice date only), then for an open installment invoice "N remaining · পরের কিস্তি <date> · <amount left on that line>", then "মিস N টি · <amount>" in the overdue colour. The missed line replaces the old "Overdue <amount>" text, so the overdue money is shown once. Returned/cancelled invoices show the dates only. The schedule inside the expansion is unchanged.
- The data was already synced and stored (`saleDate`, `finalDueDate`, schedule lines with status and `missed`; checked in field-api `planView`, contract 1.77.0): the gap was only the display.
- `planGlance()` (domain/schedule.dart): next = earliest line with money left from today on; missed = lines with money left whose status is `overdue` or whose date is before today (Dhaka business date), so a line does not stay "next" after Dhaka midnight until the next pull. New widget `InvoiceSummary`. Strings: `planInvoiceDate`, `planExpiry`, `planNextInstallment`, `planMissed`.
- Tests: `test/features/schedule_line_test.dart` (glance, Dhaka midnight), `test/features/invoice_summary_test.dart` (bn/en widget).

### Changed (owner request 2026-12-05: Home "Collected today", the branch bar, and who may edit the second phone / address; FR-M-102, master FR-CUS-016 / FR-CUS-025; no schema change)
- Home "Collected today" card stays compact when collapsed: the total with the number of collections beside it, then one line with deposited today and cash in hand (the last two only with the cash module), then the target and the "বিস্তারিত" hint. The cash and mobile / bank split sit in the opened details with the visit target, visits and the cash meter. New `todayDepositedProvider` (a failed, rejected or deleted deposit does not count; Dhaka day). Strings `todayDeposited`, `todayCashInHand` (bn + en). The opened tiles are at least 48 dp and scale with the font.
- Home top bar: the branch dropdown takes 3/5 of the row (`Expanded` flex 3, long names end in an ellipsis) and the online dot, GPS icon and bell 2/5 (flex 2, scale down on a narrow phone).
- Second phone number: the pencil and delete on an added number now need `customer.phone.change` (super admin only, field-api PR 102); everyone else with `customer.phone.manage` gets "Request change", which opens a new request for the customer. The second address already used `customer.address.manage` for direct change; field-api now gives that key to the super admin only, so staff and managers use the request-with-reason path.
- Tests: `test/features/home_collected_test.dart`.

### Changed (owner decision 2026-12-05: partial cash deposits; FR-M-059, master FR-CASH-010, contract 1.69.0; no schema change)
- The deposit sheet has an amount field (Taka, prefilled with all the cash in hand, editable); 0 < amount <= cash in hand, else a bn/en error. The confirm names the amount; the amount goes into the plan, the deposit row and the outbox `amountPoisha`.
- Cash is covered oldest-first: only the cash collections the amount covers whole are locked (`depositId`) with the deposit, plus every mobile/bank collection. One covered only in part stays unlocked; the server refuses its edit/withdraw (`COVERED_BY_DEPOSIT`) and it goes with the deposit that covers the rest.
- `planDeposit(amountPoisha:)`, `DepositPlan.withAmount`, `coveredCashCount` (deposit_rules.dart); fake API deposit rule follows the server. Strings: `cashDepositAmountLabel`, `cashDepositAmountInvalid` (new); `cashDepositCash`, `cashDepositAllHint` reworded.

### Added (owner request 2026-12-05: edit the second phone number; FR-M-102, master FR-CUS-016, contract 1.70.0 pinned; no schema change)
- A number added in the field can be edited: a pencil next to it opens a prefilled dialog with the same checks as "add number". The new number replaces the old one on the phone at once (marked as waiting) and ONE `customer_phone_edit` mutation is queued (offline-first, its UUIDv7 made once at save). Unchanged number: nothing is queued. If the server refuses, the old number comes back.
- ERP numbers have no pencil and no delete; a short note says they cannot be changed from the app.
- Replaces the earlier plan "add + remove": field-api 1.70.0 now has `PATCH /customers/{id}/phones/{number}` and the sync mutation `customer_phone_edit`. `docs/contract/openapi.yaml` is pinned to 1.70.0. The app has no generated client; the hand-written `FieldApi` needed no new call because the edit goes through sync.
- Tests: `test/flows/customer_phone_flow_test.dart` (edit in place offline, one mutation, ERP/duplicate/unchanged not queued), `test/features/customer_phones_test.dart` (`checkPhoneEdit`).

### Changed (owner request 2026-12-05: second address clearly visible; FR-M-101)
- The second address is shown in its own bordered card (outline token, larger text) on the customer page. Editing it was already there ("ঠিকানা বদলের অনুরোধ" for staff, direct edit for managers); unchanged.
- **Second phone number: not editable yet (done in the entry above).** field-api has only add (`POST /customers/{id}/phones`) and remove (`DELETE .../phones/{number}`, field-added numbers only; ERP numbers give `PHONE_FROM_ERP`). There is no change/replace phone endpoint or sync mutation; it must be added to field-api first.

### Fixed (owner report 2026-12-05: every fresh install stuck on "সংযোগ হচ্ছে… ০%"; FR-M-094, FR-SYNC-006)
- **The first download no longer hangs for ever.** The sync run caught only API errors; anything else (a server record the phone could not store, an answer it could not read) left the phase at "bootstrapping" with no error, so the screen showed "সংযোগ হচ্ছে… ০%" with no "আবার চেষ্টা". Phones already set up were not affected (they only pull).
  - One record the phone cannot store is now skipped (server data only; nothing unsynced is touched) and the download carries on.
  - Any other failure ends the run with error `APP_ERROR`, shown with "আবার চেষ্টা" like a network error.
- Tests: `test/features/sync_bootstrap_test.dart` (a bad record is skipped and the download finishes; an unreadable page shows an error, then a retry finishes).

### Fixed (owner report 2026-12-05: a deposit right after editing or withdrawing a collection was refused; FR-M-058/059)
- After an edit or withdraw (online), the phone syncs at once, so the server's new cash-in-hand figure is here before the next deposit. A deposit must hand in exactly the server's figure; with the old figure it was refused (`DEPOSIT_MUST_BE_ALL` / `DEPOSIT_EXCEEDS_ON_HAND`). Server side: field-api now sends the cash figure to managers who collect too.

### Fixed (owner report 2026-12-03: cash collected offline did not show in "cash on hand"; FR-M-049, offline-first)
- **"হাতে কত নগদ" works with no network.** The total and the list now come from this phone first (ADR-M08 online-only removed for this screen):
  - the total is this phone's figure (last server figure + cash saved here and not sent − deposits saved here and not sent), the same one Home and Cash show;
  - a cash collection saved offline is listed at once ("এখনো পাঠানো হয়নি");
  - with no network a short note says the phone's own record is shown and that a deposit needs the internet, instead of the old "এই তালিকার জন্য ইন্টারনেট লাগবে" empty screen;
  - online, the server's list is added; a collection already in it is shown once (by server id), and what this phone has not sent yet is added on top of the server's total.
- Only the deposit still waits for the network.
- Tests: `test/flows/cash_in_hand_offline_test.dart` (offline total + list, then online with no double row).

### Fixed (owner report 2026-12-03: collections "not accepted — VALIDATION_FAILED"; FR-COL-002)
- **Transaction ID lengths match field-api** before saving: bKash exactly 10, Nagad / Rocket 8–12, others 8–20. A longer bKash id used to save, then come back from sync as "not accepted". The field message names the lengths.
- The receipt-number cause is fixed on the server (field-api #67 and #68). Collections already refused keep their id; "আবার চেষ্টা" in Problems sends them again once the API is redeployed.

### Fixed (owner report 2026-12-03: a collection "waiting to upload" while the phone only said "syncing"; FR-M-032)
- **The outbox goes up before every snapshot**, not only before a paused one: after an app update that asks for a fresh snapshot (or when its first page fails), collections and other changes used to wait behind the whole download (thousands of customers), and a failed download sent nothing at all. Now anything due in the outbox is pushed first.
- **During a long snapshot**, anything saved meanwhile goes up after the current page instead of after the whole download; a failed push stays in the outbox with backoff and the download carries on.
- Test: `sync_bootstrap_test` (the outbox goes up even when a fresh snapshot fails on its first page).

### Added (owner request 2026-12-03: a customer's secondary address; FR-M-101, contract 1.65.0 pinned, FR-CUS-025, ADR-081)
- **Contract 1.65.0** pinned (field-api main e13662e).
- **Two addresses on the customer page:** the ERP address with an "ERP" label (never changed here) and the second address ("দ্বিতীয় ঠিকানা") with who added or changed it ("Name · code", "অফিস" when the office set it) and when.
  - "পাঠানোর অপেক্ষায়" while it waits to be sent; "অনুমোদনের অপেক্ষায়" with the asked-for text (or "remove"), the reason and who asked while a request is open.
  - Customer rows (Home and the customer list, search, map sheet, collect picker) show it on one line under the code, with an hourglass while a request is open. Search finds a customer by it.
- **Staff (`customer.address.request`), offline-first** through the `customer_secondary_address` mutation (UUIDv7 made once at save, also the payload's `clientId`):
  - "ঠিকানা যোগ করুন" only while there is none (one address, not a list); shows at once.
  - "পরিবর্তনের অনুরোধ" / "মুছে ফেলার অনুরোধ" with a reason (5–500); the current address keeps showing until a decision.
  - Results: added / requested / unchanged settle the local value. "Someone else added an address first" (`SECONDARY_ADDRESS_EXISTS`) keeps the text as a request and says so; nothing to retry. Another user's open request (`ADDRESS_REQUEST_PENDING`) is refused and stays in Problems ("দ্বিতীয় ঠিকানা").
- **Office users (`customer.address.manage`: super admin, AM, BM), no approval step:** "ঠিকানা যোগ করুন" while there is none, "সম্পাদনা" and "মুছুন" (reason 5–500) when there is one, offline-first through the same mutation; the server applies it at once (`applied`) and closes an open staff request as superseded. It shows as saved at once ("পাঠানোর অপেক্ষায়" only until sent), never "pending"; a refusal puts back the address it replaced. They see no request buttons.
- **History** (`/customers/:id/address-history`, `GET …/secondary-address/history`): adds, requests with their decision, office changes. Offline it says history needs internet.
- **Admin → Approvals → "ঠিকানার অনুরোধ"** (`customer.address.approve`, which now also opens the Admin tab): customer, both addresses, what was asked, who asked, reason; approve, or reject with a reason. Inbox items `customer.address_request` show the asked-for text and open Approvals.
- **Notification** `customer.address_request.decided` pulls at once; a tap opens the customer.
- **Schema 26:** `customers.secondary_address_json`, `customers.secondary_address_pending_json` (nullable); migration test from 25 (and every older schema through the chain).
- **Fixed:** `admin_cache.etag` (ETags, #91) was added to the table without a schema step, so a phone already at schema 25 had no such column and every admin cache write would fail; the schema 26 step adds it when missing (migration test from the released 25).
- `SecondaryAddress`, `SecondaryAddressPending`, `AddressChange`, `SecondaryAddressService` (`add`, `request`, `manage`), `SecondaryAddressPushHandler`, `SyncPushResult.outcome` / `requestId`, `FieldApi.secondaryAddressHistory` / `addressRequests` / `approveAddressRequest` / `rejectAddressRequest`, `Perm.customerAddress*`.
- 62 strings (bn, en). Tests: `test/features/secondary_address_rules_test.dart` (6), `test/flows/secondary_address_flow_test.dart` (6), `test/flows/secondary_address_screen_test.dart` (5, with the super-admin path), migration test 25 → 26. Goldens: customer pages regenerated (the add button), `address-*` added.

### Changed (owner request 2026-12-03: hub counts, ERP corrections, the override log, ETags; FR-M-098 / FR-M-093 amended, contract 1.63.0)
- **Fixed:** the sync engine stops when its provider is disposed (sign-out, a test's teardown): no new run starts, the background first download stops before its next page without being marked done (its saved page stays for the next run), and nothing more is reported; the snapshot callback also checks `ref.mounted`. CI saw the race once in `tracking_health_ui_test`. Test: `first_run_test` (a disposed engine stops part-way).
- **Hub counts** from `GET /admin/summary` (report.view): Approvals (pins, leave, new phones, requests), Needs attention (open items), Cash (over the limit), Promises (due today) and Attendance (absent) show a count pill; TalkBack reads it as the tile's value. An older server (404) shows no counts.
- **If-None-Match on the routes with an ETag:**
  - dashboard, an attendance day, a staff member's month, broken promises by customer, team performance, staff activity, the hub summary and the override log
  - the cached answer's ETag (stored in `admin_cache.etag`) goes out, and a 304 keeps the cached answer, marked fresh, without sending it again
  - `FieldApi.getEtag`, `adminStreamEtag`
- **The ERP as a source of a day** (`AttendanceOverride.source`, `AttendanceDay.erpCorrection`):
  - an override an ERP user made carries an **"ERP: name"** badge and reads "ERP তে সংশোধন করা হয়েছে"
  - changes in the history and in the month log are tagged "ERP: name"
  - the calendar marks such a day with its own icon and says so to TalkBack
  - a new card shows the ERP's correction (status, the ERP's times, reason, who, when)
  - staff side: My month's note reads "ERP তে সংশোধন করা হয়েছে: …"
- **The month's change log** comes from `GET /attendance/overrides` (FOS admins' and ERP users' changes); an older server falls back to the days' own history.
- The Bangla "late" status was untranslated ("late"); it now reads "লেট".
- 3 strings (bn, en). Tests: `test/flows/admin_summary_test.dart` (8); `admin_month_test` counts two changed days (an admin's and an ERP user's). Goldens: hub, staff month and day shots regenerated; `day-erp-bn-light` added.

### Fixed (owner report 2026-12-03: the map's my-location button did not go to the phone, and the blue dot sat in the wrong place)
- **Map → my-location button reads the phone afresh** (like the pin screen's GPS button), shows a spinner while it searches and then moves the map there. It used to move to the shared position, which starts from the phone's *last known* location (it can be hours old and far away) and is refreshed only every 15 minutes, on duty; with no such position the button did nothing.
- **Opening the map reads the phone once** and moves there unless the staff has already moved the map. The blue dot uses this fresh reading.
- No GPS: a message ("GPS is off" or "No GPS yet") instead of a silent button. No new strings.

### Added (owner request 2026-12-03: a staff member's work and ranking; FR-M-100 amended, contract 1.62.0)
- **Staff page → "কাজের হিসাব ও অবস্থান"** (`/admin/staff/:id/stats`, report.view), from `GET /reports/staff-activity`: a day or a month by arrows (never the future). One call for everyone in scope gives the person's figures and the ranking.
  - **Where they stand:** "কালেকশন: 4 জনের মধ্যে 1" (collections: 1st of 4), and the same for visits, kept promises and customers visited.
  - **Visits:** visits, customers visited, joint visits, distance.
  - **Collections:** field money with what the ERP has and "ERP তে বাকি" for the rest; the ERP's own figure (collected, from the field app, at the office, sales) shown apart, "not added to field money", with its time. An unlinked person or no ERP answer says so.
  - **Promises:** made / kept / broken / partly kept, and the customers promised again and again (a tap opens the customer).
  - **Field work:** pins (approved / rejected / waiting / set directly), places, phone numbers added and removed, tag requests, notes.
  - **Attendance:** present and late days.
  - **Ranking:** by collections, visits, kept promises or customers visited, with this person highlighted; another row opens their page.
- **Drill-down** (`/admin/staff/:id/stats/:kind`, `GET /reports/staff-activity/items`): the rows behind a counter, newest first; a row about a customer opens the customer.
- `FieldApi.staffActivity`, `staffActivityItems`; `admin_stats_domain.dart` (`ranking`, `placeOf`).
- 48 strings (bn, en). Tests: `test/flows/admin_stats_test.dart` (7). Goldens: `staff-*` regenerated (the new button); `stats-*` (bn/en, light/dark, 1.3) and `stats-pins-bn-light` added.

### Changed (owner request 2026-12-03: who promised and who paid; FR-M-086 amended, contract 1.64.0 pinned)
- **Contract 1.64.0** pinned (field-api main f0d3d7d, FR-PRM-009).
- **"Promised by" from the latest promise's `maker`** (`PersonRef`: id, name, home branch code) on the Promise screen rows, the Home broken card and the history. It used to come from `createdByName` or the phone's own open-promise lookup (`promiseMakersProvider`), which could name an older promise on another invoice. An older server without `maker` falls back to `createdBy` / `createdByName` and the customer's branch.
- **The owner**, the customer's assignee when it was made, is named ("রাকিব হাসান · BRL01 এর গ্রাহক") when someone else made the promise.
- **Full history from `GET /customers/{id}/promise-history`.** Each promise says who made it, then who paid towards it:
  - field collections with the collector, and "ERP তে বাকি" until the ERP has them
  - ERP payments with the field collector (or "paid at the office") and the ERP employee on the payment ("ERP তে তুলেছেন …")
  - these are shown, never summed
- A server older than 1.64.0 answers 404 for the route; the history then reads `GET /promises?customerId` as before.
- `PersonRef`, `PromiseCycleLatest.maker` / `owner`, `PromiseHistoryItem.maker` / `owner` / `collections` / `erpPayments`, `FieldApi.customerPromiseHistory`, `latestMakerLabel`, `latestOwnerLabel`.
- 7 strings (bn, en). Tests: `test/flows/promise_who_test.dart` (4); the history tests expect the 1.64.0 route. Goldens: `promises/history-*` regenerated.

### Changed (owner request 2026-12-03, staff side: who made a promise, the whole branch's broken list, invoice numbers; FR-M-086 amended)
- **Who made it:** the Promise screen rows (every tab), the Home broken card and the customer's promise history (section and full screen) say who made each promise: **"আমি"** for my own (the server's `createdBy` is me, or it was made on this phone), otherwise **"Name · branch code"** (`promiseMakerLabel`). A field staff member holds no staff directory (`user.view`), so the code is the customer's branch.
- **The broken list covers the branch:** it was limited to customers assigned to me (or unassigned). It now lists every customer of the branch the phone holds whose latest promise broke or was partly kept, a colleague's too, each naming who made it (`brokenPromiseCustomersProvider` from `branchCustomersProvider`). The other promise tabs are unchanged.
- **Invoice numbers on the customer page:** the open invoices' numbers sit under the name as highlighted chips (primary container, primary outline, mono digits, a receipt icon; TalkBack "ইনভয়েস INV-30101"), readable in light and dark.
- 3 strings (bn, en). Tests: `test/flows/promise_owner_test.dart` (4); `promise_cycles_flow_test` now expects "আমি" for the user's own promise. Goldens regenerated: home full pages, promises (screen, customer section, full history), customer detail, without a pin, ERP details, promise sheet, returned customer page, tag header and sheet, bad-tag filter.

### Changed (owner request 2026-12-03: targets with progress and set / clear; FR-M-099 amended, contract 1.62.0)
- **Targets has two tabs.**
  - **Monthly (ERP)**, from `GET /hr/performance` (target.view):
    - a summary: the share of the month gone, linked count, how many are behind
    - each person's collection and sales target as a bar with the "expected by today" line and the pace in words (এগিয়ে / ঠিক পথে / পিছিয়ে / টার্গেট নেই); TalkBack reads the figures and the pace
    - the furthest behind on top; people without an ERP employee say so
    - month arrows (up to next month, since targets are set ahead)
    - a stale ERP answer is labelled with its time; ERP HR switched off says so, and the Daily tab still works
  - **Daily (field)**: today's FOS daily target per person, with the field month to date as a bar (`fos` of the same answer). ERP and field money are never added together.
- **Set / remove a target** (new `Perm.targetManage`, `target.manage`):
  - tapping a linked person opens a sheet with collection and sales targets in taka (Bangla or Latin digits) and a note
  - a confirmation names the person, the month and both amounts; then `PUT /hr/targets` (one person)
  - "remove target" sends both as null
  - an empty form, `not_linked`, `ERP_REJECTED` and HR off are said in words; nothing is optimistic
- **HR & salary target card:** the ERP target as the same bars with the share of the month gone, "not linked" when there is no ERP employee, and the ERP time (stale in warning colour).
- `FieldApi.hrTeamPerformance`, `hrSetTargets`; `admin_targets_domain.dart` (`paceOf`, `barOf`, `monthSharePct`, `TeamPerf`).
- 27 strings (bn, en). Tests: `test/flows/admin_targets_test.dart` (10). Goldens: `staff-hr-*` regenerated; `targets-*` (bn/en, light/dark, 1.3), `target-sheet-bn-light` and `targets-daily-bn-light` added.

### Fixed (owner report 2026-12-03: first login stayed on "connecting", then a network error; FR-M-094 amended, ADR-M56)
- **Cause:** field-api fills a `/sync/bootstrap` page within a 15 s work budget and a Vercel call may run 60 s, but the app gave up after 30 s (`receiveTimeout`). The snapshot never retried a page and kept its cursor only in memory, so one slow page (a cold start, a branch's customers) failed the whole first download, Retry began again at page 1, and the screen said "check internet" for any error.
- **Fix:**
  - snapshot (and pull) pages wait 75 s (`syncLongTimeout`) and ask for `limit=50`
  - each page is retried on a timeout, a 5xx or a lost connection (2 s, 5 s, 10 s)
  - the cursor and counts are saved after every page (`sync.snapshotCursor`, `sync.snapshotProgress`), so Retry, the next kick, a killed app and a restart continue where it stopped; a saved cursor the server refuses (400) starts over once; a 410 starts over
  - the failure says which kind it was: no internet / the server slow / a server problem / the code, with "N records are already saved"
- **Progressive first download:**
  - the app opens after the snapshot's first page (permissions, flags, settings, today's attendance; `sync.snapshotEssentials`)
  - the rest continues in the background through the same engine (periodic, foreground and background sync), with "ডাউনলোড চলছে · এ পর্যন্ত 1,240" under the Home header, or "ডাউনলোড থেমে আছে" with a tap to continue
  - the outbox is pushed before a background snapshot continues
  - the server sends no totals, so the chip shows the count so far (a total needs field-api first)
- `syncStatusProvider` now starts with the engine's current status, so a screen opened after a run sees how it ended; the HR re-check skips that first value.
- 7 strings (bn, en). Tests: `test/flows/first_run_test.dart` (8): limit and timeout; a page timing out twice; failing after the first page lets the user in and the next run resumes at the saved cursor; the first page failing (offline / timeout / server) keeps the screen with the right words; a refused saved cursor; push before a background snapshot; the Home chip; the download screen's words.

### Changed (owner request 2026-12-03: needs attention with context, promises by customer; FR-M-099 amended, contract 1.62.0)
- **Needs attention:**
  - each item shows its `typeLabel` ("কথা রাখেননি", not `promise.broken`) and a context line: "সজীব আহমেদ · BRL01 · হাসান আলী (C-1006) · ৳3,000, 12 নভেম্বর এ দেওয়ার কথা · 3 বার কথা রাখেননি", then the summary and the time; the severity icon is coloured and read out in words
  - a tap opens a sheet:
    - priority, staff, customer, promised amount and date, break count, raised at
    - "গ্রাহক খুলুন" / "স্টাফ খুলুন" (or the admin screen the server's `link` belongs to)
    - **snooze** (`POST /inbox/{id}/snooze`): 1 hour, tomorrow 09:00 Dhaka, 3 days
    - "সমাধান হয়েছে" after a confirmation
  - an Open / Snoozed switch (`GET /inbox?status=`)
- **Promises:**
  - a promise row shows the customer's break count and the owner as "name · code"
  - with `report.view`, a "গ্রাহক অনুযায়ী" view (`GET /reports/broken-promises?groupBy=customer`, last 30 days): the period totals, then each customer with broken / partly kept counts, all-time count, last date, the staff involved (with counts) and the promised and paid amounts, labelled as not a balance; a tap opens the customer
- `FieldApi.snoozeInbox`, `brokenPromises`; `InboxRow` context, `inboxRoute`, `snoozeUntil`, `BrokenByCustomer`.
- 32 strings (bn, en). Tests: `test/flows/admin_attention_test.dart` (8); the inbox flow test now resolves from the sheet. Goldens: `inbox-bn-light` regenerated; `inbox-en-dark`, `inbox-bn-light-scale130`, `inbox-sheet-bn-light`, `promises-by-customer-bn-light` added.

### Changed (owner request 2026-12-03: "Name · branch code" everywhere in Admin; FR-M-098 amended, contract 1.61.0)
- **Staff directory:** `GET /users/directory` (user.view) is kept in `admin_cache` per user and loaded once per sign-in. Later loads send `since` (the previous `serverTime`) and merge the changed rows by id. It is kept until sign-out or user switch; a 403 drops it.
- **One label everywhere:** `adminStaffLabelProvider` / `staffLabel` show "সজীব আহমেদ · BRL01". The name and home-branch code come from the directory; when the directory doesn't know the person, or the user lacks `user.view`, the row's own name and its `branchCode` (`LatestLocation` / `TrackingStatusRow`, 1.61.0) are used. The code is never added twice. Used on:
  - live map markers, tracking and location rows, the staff sheet
  - the attendance board, day screen title
  - staff list and page, targets
  - collections (row, sheet, void / resolve confirmations), cash and deposits, promises (owner with `owner.branchCode`)
  - leave and phone approvals, notice recipients, HR data problems, phone sync rows
- Rows now keep the user id they were sent (`collector.id`, deposit / leave / sync `userId`, promise `owner.id`).
- `FieldApi.userDirectory`. Tests: `test/flows/admin_staff_name_test.dart` (5); 3 admin flow expectations now read "name · code". Admin goldens regenerated.

### Changed (owner request 2026-12-03: readable settings and audit; FR-M-100 amended; contract 1.63.0 pinned)
- **Contract 1.63.0** pinned (`docs/contract/openapi.yaml` from field-api main 3a7b042). The app's client is still the hand-written `FieldApi` facade (ADR-M04 interim), so "regenerate" means the new calls are added by hand: `settingsCatalog`, `auditCatalog`, and `audit(group:)`. The other 1.61–1.63 additions (users directory, inbox context, HR targets, staff activity, ERP override source, admin summary, ETag) come in the next PRs.
- **Settings** now come from `GET /settings/catalog`:
  - grouped in the server's order, each with its bn/en label and the value in force in words ("৳60,000", "15 মিনিট", "চালু")
  - where the value comes from (ডিফল্ট / সব ব্রাঞ্চে / এই ব্রাঞ্চে); a sensitive value stays "লুকানো"; a deprecated one is greyed with "আর ব্যবহার হয় না" and listed last in its group
  - a search over label, help, key and value, and "শুধু বদলানোগুলো" (changed from default only)
  - a sheet with the help, default, allowed range, options, per-branch, last change, and the key in small type
  - still read only (admin-web has the forms); no raw key on the list
- **Audit log:**
  - group chips from `GET /audit/catalog` (`GET /audit?group=`)
  - each entry shows the action in words, "actor · branch code → target (code)" (a setting's raw key is not shown as its code), the server's one-line summary and the time, with an icon per group
  - a tap opens the entry: who, about whom, when, reason, and the before / after with changed fields first (old struck in red, new in green; TalkBack reads "field: old to new")
- `flattenSettings` and `AuditRow` were removed.
- 28 strings (bn, en). Tests: `test/flows/admin_catalog_test.dart` (5). Goldens: `audit-en-light` regenerated; `settings-*` (bn/en, light/dark, 1.3), `setting-sheet-en-dark`, `audit-bn-light` and `audit-sheet-bn-light` added.

### Changed (owner request 2026-12-03: attendance by month and the override of any day; FR-M-098, FR-M-093 amended)
- **Staff page → মাসের হাজিরা:** a Saturday-first month calendar from `GET /attendance/days?userId&from&to` (up to today). Each day is coloured by what it counts as (the override wins): present, late, half day (with a mark), absent, leave, off / holiday, today still open, no record. Days an admin changed carry a mark. Every cell has a TalkBack label ("3 নভেম্বর: অনুপস্থিত. অ্যাডমিন বদলেছেন"). Below the calendar are the month's counts as a legend and "এই মাসে অ্যাডমিনের পরিবর্তন", every override change newest first with from → to, reason, who and when. Month arrows go back, never past this month. A day or a log line opens that day.
- **Day screen:** arrows move to any earlier day (never past today), so a past day can be changed with a reason in place; the form says so. Without `attendance.override` the screen explains that changing needs that permission on the role (admin-web) instead of showing nothing. A change also refreshes the staff member's month.
- **Staff side (FR-M-093):** the day a tapped "attendance changed" push opens is pinned above My month in one sentence: "13 নভেম্বর তারিখে আপনার হাজিরা রফিক (অ্যাডমিন) "অনুপস্থিত" করেছেন: কারণ".
- An override change from no override reads "রেকর্ড অনুযায়ী → …" instead of "— → …".
- 27 strings (bn, en). Tests: `test/flows/admin_month_test.dart` (6); a new check in `attendance_override_test.dart`. Goldens: `staff-bn-light`, `day-*` and `override/month-*` regenerated; `staff-month-*`, `day-past-bn-light` and `day-no-override-bn-light` added.

### Changed (owner request 2026-12-03: live staff map; FR-M-098 amended)
- **Markers:** each staff member is an avatar with initials, ringed by freshness (live / old / lost), with "নাম · শাখা কোড" under it (the code from the branches of the customers on the phone); markers within 56 dp merge into a numbered cluster that zooms in on a tap. A legend and a "show everyone" button sit on the map; the map fits all markers with room for their labels.
- **Auto refresh:** the screen asks again every 60 s while it is open ("এই স্ক্রিন খোলা থাকলে প্রতি মিনিটে আপডেট হয়"); pull to refresh still works.
- **Staff sheet:** a marker or any tracking / location row opens a sheet with last seen, freshness, battery, GPS accuracy, a fake-location warning, today's visits and collections, tracking health, and buttons: call (`user.view`, phone from `GET /users/{id}`), staff page, today's attendance day, today's route.
- **Route of a day** (`/admin/live/:userId/route`, `location.history.view`): `GET /location/history` (encoded polyline) and `GET /location/stops` on a map with numbered stops (green when a visit was recorded), and the stops as a list with time, dwell, customer and distance from the pin; earlier days by arrows, never the future.
- `FieldApi.locationHistory`, `locationStops`; `Perm.locationHistoryView`; `decodePolyline`, `RouteStop`, `StaffRoute`, `initialsOf`.
- 13 strings (bn, en). Tests: `test/flows/admin_live_test.dart` (8); `live-bn-light` regenerated, `live-sheet-bn-light`, `route-*` (bn/en, light/dark, 1.3) added.

### Changed (owner request 2026-12-03: pin approvals with a map; FR-M-099 amended)
- Each waiting pin correction on Approvals shows a 180 dp map: the customer's current pin (grey) and the proposed one (brand), a dashed line with "242 মি সরবে", the GPS accuracy circle ("সঠিকতা ±12 মি"), a legend, and "প্রথম লোকেশন" when the customer had none. Who, how (দরজায় দাঁড়িয়ে GPS / ম্যাপে বাছা), how far the phone was, a fake-GPS mark and "ছবি আছে" are on the row.
- A tap opens the full review (`/admin/pins/:id`): a pan / zoom map, a fake-location warning, the method, accuracy, phone distance, move, note, the photo (`GET /media/{id}/url`, a 5-minute link) and "গ্রাহক দেখুন", with approve / reject at the bottom; the confirmation names the customer, who proposed it and the move. After a decision the list updates and the review closes.
- `PinProposal` now reads `lat`, `lng`, `customer.current`, `accuracyM`, `photoMediaId`, `autoApplied` (all in contract `LocationProposal`); `FieldApi.mediaUrl`. Satellite tiles are not offered: the contract's app config has one tile provider and no satellite one (contract first).
- 19 strings (bn, en). Tests: `test/flows/admin_pins_test.dart` (5); approvals goldens regenerated, `pin-review-*` added.

### Changed (owner request 2026-12-03: admin screens open at once; FR-M-098 amended, ADR-M55, schema 25)
- **Admin cache:** new table `admin_cache` (`user_id`, `key`, `json`, `fetched_at`, `etag`; schema 25, migration test from 24). Each admin screen's last answer is stored as the server's raw JSON for the signed-in user; a screen shows it at once with "{time} পর্যন্ত · আপডেট হচ্ছে…" and a thin bar while it asks the server again, then the fresh answer. A failure keeps the cached answer with its time and why; a 403 drops it. `wipeAll` empties it on sign-out and when another user signs in; it holds read-only server copies only (no outbox, collections or media). Search results are not cached.
- **Kept ~60 s:** a closed admin screen keeps its answer for a minute (`keepAdminAlive`), so going back and forth asks nothing.
- **Progress:** a fetch of several parts shows "লোড হচ্ছে 3/7 · 42 %" (first load) or "আপডেট হচ্ছে 3/7" (with cached data). The staff list and the names on the board, phones and devices are fetched per known branch in parallel (each paged) and merged once per user.
- Pull to refresh on an admin screen waits for the server's answer, not the cached one.
- 3 strings (bn, en). Tests: `test/flows/admin_cache_test.dart` (8), migration 24 → 25.

### Fixed (owner report 2026-12-03: "Admin screens need internet" on mobile data; FR-M-098)
- **Offline only means offline.** `ApiException.kind` tells a missing connection (`offline`) from a timeout (`timeout`), a 5xx such as 503 `ERP_UNAVAILABLE` (`server`) and a 4xx (`client`); `isNetwork` still means "retryable" for the outbox. The sync engine marks the phone offline only for a missing connection, so a slow or failing server no longer turns the dot grey until a full sync succeeds.
- **Admin screens:** a server or ERP problem is `AdminError.server` ("সার্ভার বা ERP তে সমস্যা — {time} এ লোড করা তথ্য দেখানো হচ্ছে", "সার্ভারে সমস্যা" with a retry), never "no internet". The hub's offline banner follows the last admin call and the phone's own connectivity (`adminReachabilityProvider`). An optional part that answers 5xx (e.g. a staff member's phone health) is left out instead of failing the screen.
- Parallel admin reads (live staff, cash, promises, ERP and sync, staff details, HR) now wait for all their requests together; before, a second failure could go unhandled.

### Changed (owner request 2026-12-03)
- **Feature flags are no longer in the app** (admin-web keeps them): screen, route, hub entry, `flag.manage` in the tab's keys and the flag calls are gone.
- **Admin hub groups:** আজ (dashboard, live staff, attendance, needs attention, find) · অনুমোদন · স্টাফ (staff, targets) · টাকা (collections, cash, promises) · অফিস (notices, audit, settings) · অফিস · টেকনিক্যাল (ERP and sync, HR data problems); each group is one card with divided rows.
- 9 strings added, 14 removed (bn, en). Tests: `test/core/api_failure_kind_test.dart` (4), 3 new admin flow tests; hub goldens regenerated, `server-problem-bn-light` added, `flags-bn-light` removed.

### Fixed (owner report 2026-12-03: my ERP HR screens never came back after the office turned the link on; FR-M-092)
- The phone remembered "off" for good: once it had seen `erp.hrSync` off, the Me entry and the Settings row were hidden, so no screen opened and nothing asked the server again. Now `hr.feature` keeps when the server said it (`{"v", "at"}`; an older app's bare value counts as old), and while it says off (or nothing) the phone asks again with one `GET /hr/me/schedule` at start and after every successful sync, at most once an hour (`hrRecheckProvider`, `hrNeedsRecheck`). Any HR change on the sync feed (`hr_month`, `hr_schedule`, `payslip`, `hr_performance`) turns it on at once. A known "on" is never re-asked in the background.
- `reason: erp_hr_off` no longer hides the screens: they stay with "HR off in the ERP" (like `not_linked` and `erp_unavailable`); only `hr_sync_off` and 403 `FEATURE_DISABLED` hide them.
- No new strings, no schema change. Tests: 7 in `test/flows/hr_flow_test.dart` (frozen clock: stale off, legacy value, the hour, sync trigger, feed, erp_hr_off, the rule).

### Added (owner request 2026-12-02: admin features in the app; FR-M-100, ADR-M55) — phase 3 HR and office
- Hub section **অফিস**: notices, HR data problems, audit log, feature flags, settings (read only), ERP and sync.
- Staff page: **HR and salary** (the ERP's attendance month, payslip, advance, target; each part with its own key), reset password (temporary password shown once), deactivate with a reason / activate, unbind a phone with a reason.
- Notices: read counts, who has not read, send a new notice (Bangla required, English optional) after a confirmation.
- Flags: switch a default with a reason; locked flags disabled; branch values left unchanged. ERP: link health, phones stuck first, "sync from ERP now" (queued).
- `FieldApi` gains 17 calls; `FakeFieldApi.admin` serves them. 85 strings (bn, en). Tests: `test/features/admin_more_rules_test.dart` (6), `test/flows/admin_more_flow_test.dart` (8), 7 more goldens.

### Added (owner request 2026-12-02: admin features in the app; FR-M-099, ADR-M55) — phase 2 operations
- Admin hub gains **অপারেশন** (needs attention, collections, cash, promises, find) and **স্টাফ ও অনুমোদন** (approvals, staff, targets).
- **Collections:** today / ERP তে বাকি / conflicts; void (before posting) and conflict decisions (retry, advance, refund, void) with a dialog naming amount and customer, a reason ≥ 5, never optimistic; the resolve Idempotency-Key is made once per decision and reused on retry.
- **Approvals:** leave, pin corrections, staff tags, new phones; reject needs a reason.
- **Inbox**, **cash** (positions, latest deposits), **promises** (broken without follow-up, due today), **find** (customers open the app's customer page, staff the staff page), **staff** (details, phone health, devices, today's attendance), **targets**.
- `FieldApi` gains 20 calls; `FakeFieldApi.admin` serves them, `FakeFieldApi.onRequest` sees headers. 100 strings (bn, en). Tests: `test/features/admin_ops_rules_test.dart` (8), `test/flows/admin_ops_flow_test.dart` (10), 8 more goldens.

### Added (owner request 2026-12-02: admin features in the app for the super admin; FR-M-098, ADR-M55) — phase 1 monitoring
- **Admin tab** (fifth bottom tab "অ্যাডমিন" / "Admin") for users whose server snapshot holds `report.view`, `location.view`, `attendance.view` or `attendance.override`; field staff never see it, and a direct visit says "no access". New feature `lib/features/admin/` (no flag, no schema change, no table).
- **Dashboard** (`GET /dashboard/overview`): collected today, in the ERP vs "ERP তে বাকি" (pending in ERP, not an official balance), this month, attendance today, work today, cash, ERP last sync, "as of" time.
- **Live staff** (`GET /location/latest`, `GET /tracking/status`): map coloured by freshness, tracking health with problems first, last locations with battery / mock / approximate marks.
- **Attendance board** (`GET /attendance/days`, names from `GET /users`): grouped by state for a date, today by default.
- **Day and override** (`PUT /attendance/days/{userId}/{date}/override`, `attendance.override`): status chips, reason ≥ 5 characters, confirmation naming person, date, status and reason, server errors (future date, own day, ERP locked) in words, override in force with ERP state and history.
- Online only (ADR-M08 exception): nothing queued or stored; offline shows the last answer with its time or "needs internet"; 403 shows "no permission". `FieldApi` gains 8 admin reads / actions; `FakeFieldApi.admin` serves them for demo and tests.
- 100 strings (bn, en). Tests: `test/features/admin_rules_test.dart` (15), `test/flows/admin_flow_test.dart` (13), `test/screenshots/admin_test.dart` (11 goldens).

### Changed (owner 2026-12-02: the company name once per screen)
- Login: the hero no longer repeats the name under the wordmark. Its title is "লগইন করুন" / "Sign in" and its subtitle the existing "ব্রাঞ্চ ম্যানেজারের দেওয়া ফোন নম্বর ও পাসওয়ার্ড দিন"; the same line and the "লগইন" heading are gone from the form below. Every other screen already showed the name once: the PIN, first-download and splash screens have only the wordmark plus their own task title, the receipt prints the name without the wordmark, and the forced password change, consent and permission screens show no brand. 1 string (bn, en). Test: `test/flows/brand_once_test.dart`; screenshot 01-login regenerated.

### Changed (owner request 2026-12-02: a shorter overlay on the map)
- "লোকেশন নেই N >" is now a compact amber chip beside "ম্যাপে N জন" on one row, tight under the filter chips (was a full-width banner on a row of its own). Same list on tap, 48 dp targets, text ellipsized and the row wraps at 320 dp / 130 % text; TalkBack still reads "N জনের লোকেশন নেই". 1 string (bn, en). Test: `test/flows/map_counts_row_test.dart`; screenshots 07, 16, 17 regenerated.

### Added (owner request 2026-12-02: back from the password login to the PIN; FR-M-097)
- After "পিন ভুলে গেছেন?" the password login shows "PIN দিয়ে লগইন করুন", and Android back also returns to the PIN screen, only when this phone has a PIN for the signed-in user (`SessionState.canReturnToPin`, set by `usePassword()` from the PIN screen). Never on a first login, after logout, after an expired session or after 5 wrong PINs; the wrong-PIN count is kept on the way back, lockouts unchanged. 1 string (bn, en). Test: `test/flows/pin_return_test.dart`.

### Changed (owner request 2026-12-02: the brand name instead of the "হ" monogram)
- `BrandMark` is now a wordmark: the company name (`appName`: "হাওলাদার ইলেকট্রনিক্স" / "Howlader Electronics") on the brand plate, drawn from tokens, one line, scaled down to fit (checked at 320 dp and font scale 1.3 in bn and en; TalkBack reads the name). It shows on the PIN screen, login and onboarding heroes, the splash and the first download. The receipt header already printed the name next to the monogram, so the monogram is simply gone there. App-icon assets are unchanged (the monogram was drawn in code only). Test: `test/core/brand_wordmark_test.dart`.

### Changed (owner request 2026-12-02: no wait without feedback; FR-M-096)
- **Attendance:** after the selfie, a blocking overlay "হাজিরা দেওয়া হচ্ছে…" with a spinner covers the location fix, the photo and the local save (back does nothing, nothing can be tapped twice). It becomes a tick ("ফোনে সেভ হয়েছে"), then a snack ("কাজ শুরু হয়েছে। নেট এলে অফিসে যাবে।", with today's late in the same snack at work-in). The work-in / work-out button spins meanwhile. New `runBlocking`, `ButtonSpinner`, `BusyLabel` (`lib/core/ui/busy.dart`).
- **Button spinners** (the buttons were already disabled while waiting, now they show it): visit save, promise save, deposit, change password, leave request, co-work send / leave, place add / move, possible customer save, map pin, phone number save, staff request send / comment / reopen. Collection save already had one. Pull-to-refresh already covers every list screen (`docs/pull-to-refresh-audit.md`); handover accept / reject keep their plain disabled state (one shared flag would spin the wrong button).
- 4 strings (bn, en). Tests: `test/core/busy_test.dart`, `test/flows/attendance_submit_feedback_test.dart`.

### Changed (owner request 2026-12-02: show / hide passwords and PIN; FR-M-095)
- Every password field has an eye that shows and hides it: login, the forced password change and the change-password screen (current, new, confirm), through the new `PasswordField`. The PIN pad (set-up and unlock) has an eye that shows the digits instead of the dots. TalkBack: "পাসওয়ার্ড দেখান" / "পাসওয়ার্ড লুকান", "PIN দেখান" / "PIN লুকান" (bn "পাসওয়ার্ড দেখুন" became "দেখান"). 2 strings (bn, en). Tests: `test/core/password_toggle_test.dart`.

### Changed (owner request 2026-12-02: real progress for the first download; FR-M-094)
- The first download after login and a full resync show the percentage, what is loading with the records stored so far ("গ্রাহক লোড হচ্ছে: 1,240"), a tick per finished entity, then "সম্পন্ন" for a moment before Today. The numbers are real: the server sends no totals, so the bar is the share of the snapshot's entity stages already passed (the contract's fixed order) and reaches 100% only on the last page; the old made-up `1 − 1/(pages+1)` estimate is gone. Offline or an error still shows the retry. The customer list shows the same progress while a resync runs. New `BootstrapProgress` (`SyncStatus.bootstrap`), `SyncProgressView`, `Fmt.count`. 10 strings (bn, en; two entity names reuse the sync centre's). Tests: `test/core/bootstrap_progress_test.dart`.

### Added (owner request 2026-12-02: an admin's override of an attendance day; FR-M-093, ADR-M54, contract 1.60.0)
- **Contract 1.60.0** pinned by hand from the coordinator's summary of field-api `feat/attendance-override-1.60.0` @ `92845b4` (this session could not read field-api): `AttendanceDay.countedPresent`, `override`, `overrideHistory`, flag `overridden`; push `attendance.overridden`.
- **Schema 24:** `attendance_day.counted_present`, `attendance_day.override_json` (nullable). Migration test from 23.
- Hub (today and history), the Today card and My month show "অ্যাডমিন পরিবর্তন করেছেন: <result>" with the reason, who and when (`OverrideNote`, info tone, one TalkBack label). My month shows the present days from `countedPresent`. Today's late estimate yields to the overridden server day.
- Push `attendance.overridden`: pulls at once (debounced like `sync`), shown on the `general` channel while in front; a tap opens My month on that day (scrolled to and marked). New: `PushMessageDef.openRoute`, `PushMessage.opened` (FCM `onMessageOpenedApp` / `getInitialMessage`), `ReminderScheduler.showNow(payload:)` + `taps`, `pushOpenRequestsProvider`; the app navigates once signed in.
- 16 strings (bn, en). Tests: `test/flows/attendance_override_test.dart` (8), migration 23 → 24, `test/screenshots/override_test.dart` (5 goldens). The 5 existing "my month" late goldens were regenerated: they gained the present-days line.

### Added (owner request 2026-12-01: my ERP records on the phone; FR-M-092, ADR-M53, contract 1.59.0)
- **Contract 1.59.0** pinned (field-api `main` @ `799b8fd`, PR #58, FR-HR-001..006, ADR-077). No schema change (still 23), no new table, no permission key, no feature flag.
- **New feature `lib/features/hr/`** with five self-service screens, all reading the ERP online (ADR-M08 exception) and keeping each answer on the phone for offline reading:
  - **আমার হাজিরা (ERP)** (`/hr/attendance`): the month's days as the ERP graded them — late kind, half duty, off-day duty, overtime, and a correction with the office's reason — plus the month summary (days payable and deducted, present / absent / half days, small and big lates, off-day duty with its pay, overtime, pending). Says whether the figures are the ERP's ("ERP অনুযায়ী") or the app's own ("অ্যাপের হিসাব", with the reason), and how old the ERP's answer is.
  - **আমার weekly off** (`/hr/off-days`): the coming off days with "কাজ করব" / "ছুটি থাকব" while the window is open (00:00 Dhaka two days before until 12:00 Dhaka on the day), "দুপুর ১২টা পর্যন্ত বাছতে পারবেন", a countdown in the last day, and "৪টার আগে হাজিরা দিলে ৩০০ টাকা off-day duty". Online only (the contract has no sync mutation for it): offline nothing is queued and the user is asked to try again with network; `OFF_DAY_PLAN_WINDOW` and `ERP_REJECTED` have their own words. A Home card asks about the nearest off day still unanswered.
  - **আমার বেতন** (`/hr/payslip`): components (mobile allowance among them), gross and the ERP's per-day rate, each deduction with the days behind it ("৳৫০০ × ৩.৫ দিন"), the additions (off-day pay, bonuses), the advance taken off and carried forward, net, paid / unpaid, and draft vs finalized.
  - **আমার অগ্রিম** (`/hr/advances`): still owed, taken, recovered, what the next payslip will take, and each advance with its monthly deduction.
  - **আমার target** (`/hr/target`): the ERP's sales and collection target, what it attributes to the staff member, its own achievement percentages, what is left and what that is per working day still to come, and the per-branch breakdown; it states that the app's daily target (FR-COL-015) is a different thing.
- **The owner's rules in the user's own words** on the attendance and salary screens: per day = gross ÷ ৩০; one absent day = one day; a big late = half duty; ৩টি ছোট late = one day; off-day duty before 4 pm = ৩০০ টাকা (or the staff member's own rate, with the month's real amount when the ERP sent it); overtime after 9 pm on off days.
- **The feature hides itself** when the office has not turned `erp.hrSync` on: 403 `FEATURE_DISABLED`, and `reason: hr_sync_off` on the two routes that answer with the app's own figures instead of refusing. The answer is remembered on the phone (`hr.feature`), so the Me card, quick actions, settings row and Home card stay away offline too. `NOT_LINKED_TO_ERP` keeps the feature and says "ERP এ আপনার employee জোড়া নেই, office এ জানান".
- **Office changes reach an open screen:** pull handlers for the sync entities `hr_month`, `hr_schedule`, `payslip` and `hr_performance` store the answer the change feed carries (a `delete` empties it, so a payslip taken back leaves nothing stale). Cache keys `hr.month.*`, `hr.schedule.*`, `hr.offdays.*`, `hr.payslips.*`, `hr.performance.*` in `kv_settings`.
- API client: `hrMyAttendance`, `hrMySchedule`, `hrMyOffDayPlans`, `hrSetMyOffDayPlan`, `myPayslips`, `hrMyPerformance`. Fake API: the `hr` routes with `hrSync`, `hrLinked`, `hrErpDown`, the per-month answers, `hrPlanPuts` and `hrPlanRefusal`, and the server's own off-day window.
- 135 strings (bn, en). Tokens only; ≥ 48 dp targets; TalkBack labels on the source line and every day row.
- Existing screenshots regenerated, no code of theirs touched: the three Settings pictures gained the new "অফিসের হিসাব (ERP)" row in the Work section, and the three bad-tag Home pictures scroll to a slightly different place because Home now has one more extension-card slot (a `SliverList` estimates the extent of children it has not built, so `Scrollable.ensureVisible` in that test lands a little lower). Home itself is unchanged — checked pixel for pixel with the card registered and removed.
- Tests: `test/features/hr_rules_test.dart` (31 unit tests: the window at every edge and across a month end, working days left, what is left per day, and reading each ERP answer), `test/flows/hr_flow_test.dart` (23: fetch and cache, offline, the feature off, not linked, the ERP down, the change feed, a payslip taken back, the choice saved / too late / refused / offline, and every screen in bn and en), `test/screenshots/hr_test.dart` (25 goldens: five screens × bn/en × light/dark + font scale 1.3).

### Changed (owner decision 2026-11-30: the location gate blocks only on duty; amends FR-M-090, ADR-M51 (4))
- The location gate ("Allow all the time" + GPS on) now blocks the app **only while on duty** (on duty or on a break). Off duty the app opens whatever the location settings are (CLAUDE.md §2.6). At work-in the gate checks again at once and shows its steps if one is missing; at work-out it lifts. `LocationGateScreen` takes `onDuty` (from today's attendance in `app.dart`). Tests: `test/core/location_gate_test.dart` (off duty never blocks; work-in shows the gate, work-out lifts it).

### Added (owner decision D-1 done 2026-11-30: push notifications over FCM; FR-M-091, ADR-M52)
- **FCM transport:** `firebase_core` + `firebase_messaging`. `google-services.json` is never committed (already in `.gitignore`); CI writes it from the `GOOGLE_SERVICES_JSON` secret before the APK build and fails with a clear message when the secret is missing or has no Android client for `bd.howlader.staff_app`. The Gradle plugin `com.google.gms.google-services` 4.4.4 is applied only when the file is there, so local/debug builds and all tests run without Firebase (`initFirebasePush()` answers false → `NoPushTransport`). Demo mode never uses push.
- **Token registration:** at sign-in (and app open signed in) `POST /devices/push-token {deviceId, fcmToken}` (the contract's body; the old unused client method sent `{token}`), again whenever FCM rotates the token; a failed registration is retried on app resume and network back. Sign-out deletes the token (field-api drops it at its next send).
- **Messages:** in front (`onMessage`) and in the background (top-level `@pragma('vm:entry-point')` handler, forwarded to the running app over `IsolateNameServer`) every message's data goes to `PushRouter`: `sync` → `PushSyncTrigger` (FR-M-088), `tracking.wake` / `tracking.alert` → the location feature (FR-M-090). With the app not running, the new native `TrackingWakeReceiver` restarts the location service on `tracking.wake` while on duty (reason `wake`; it then reports its state with the tracking token); visible pushes are shown by Android.
- **Visible pushes while the app is open** (promise reminders, notices, …) are shown on the existing channels: `promises`, `tracking_alerts`, and a new `general` channel (manifest default for pushes without a channel). All three are created at sign-in with names in the app's language. `ReminderScheduler.showNow` takes a `channelId`; new `createChannels`.
- POST_NOTIFICATIONS (Android 13+) was already asked in onboarding's permission primer; unchanged.
- Strings `pushChannelPromises`, `pushChannelGeneral` (bn, en). No schema, table, token or permission key change. Fake API: `pushTokens`, `pushTokenFails`.
- Tests: `test/flows/fcm_push_flow_test.dart` (registration, rotation, retry, routing, channels, forwarding, logout, no-Firebase fallback), `android/app/src/test/.../TrackingWakeReceiverTest.kt`.

### Added (owner request 2026-11-30: tracking that does not stop silently; FR-M-090, ADR-M51, contract 1.58.0)
- **Contract 1.58.0** pinned (field-api `feat/tracking-watchdog-1.58.0` @ `898c66e`, PR #57, FR-LOC-014..018, ADR-076). No schema change.
- **State events from the native service** (only on duty): `gps_off` / `gps_on`, `permission_changed`, `service_started` (reason app / wake / boot / app_updated / restarted_by_system), `service_stopped`, `app_killed_detected`, `boot`, `battery_saver_on/off`, `mock_detected`, with `gpsOn`, `permission` and `batteryOptimized`. Queued on the phone and sent with the tracking token as `states` on the points upload, or alone on POST /location/state; the app sends the queue with the access token when it is open. Rules in the pure `TrackingStates.kt`.
- **GPS off on duty:** a high-priority alert "GPS বন্ধ — এখনই চালু করুন" sounds again every 3 minutes until GPS is on; tapping it (or the duty notification) opens Google Play services' one-tap "turn on location" box (the location settings screen without Play services).
- **Heartbeat when standing still:** with no point for 5 minutes the native service asks for one fresh fix, so a standing phone is not taken for a dead app.
- **Location gate:** the app (and so duty) needs location "Allow all the time" and GPS on; three guided steps (allow → all the time → GPS one tap) tick themselves and the app opens by itself. Battery optimisation check unchanged.
- **Nothing without location** (`tracking.requireLocationForActions`, default true): visit, collection, promise and (on duty) a new possible customer are held back without a fix, with the reason and the step that fixes it; with the setting off they save with `geoUnavailableReason`. Promises now send `geo` / `geoUnavailableReason`; on-duty prospects without a location send `geoUnavailableReason`. The prospect form's location switch is fixed on while the rule is on.
- **Watchdog pushes:** `tracking.wake` (data-only: on duty, restart the service with reason wake, report the GPS state, fresh point + heartbeat; repeats within 1 min folded; nothing off duty) and `tracking.alert` (shown in the user's language while the app is open) via the new push router and the manifest extension point `PushMessageDef`. The FCM transport came with FR-M-091.
- `ReminderScheduler.showNow` (visible notification now). Fake API: POST /location/state (400 on unknown fields), `states` on points, `locationStates`, `requireLocationForActions`.
- Strings in bn and en. No new token, permission key, schema or table. Android: `play-services-location` (already pulled in by geolocator) for the one-tap dialog; `junit` for the Kotlin tests (CI runs `testDebugUnitTest` after the APK build).
- Tests: `android/app/src/test/.../TrackingStatesTest.kt`, `test/core/action_location_test.dart`, `test/core/location_gate_test.dart` (bn, dark, text 1.3, 48 dp), `test/flows/tracking_watchdog_flow_test.dart`. The test phone in `test/flows/helpers.dart` now grants "Allow all the time" (duty needs it); the attendance diagnostics probe test expects `always` accordingly.

### Added (owner request 2026-11-30: why attendance has no location or photo; FR-M-089, ADR-M50, contract 1.57.0)
- **Contract 1.57.0** pinned (field-api `feat/attendance-diagnostics-1.57.0` @ `27e6f0a`, FR-ATT-016, ADR-075; includes 1.56.0). No schema change.
- **`selfiePending: true`** on an `attendance_event` whose selfie was taken and queued (the event goes before its photo, ADR-M19), so the office sees "photo taken, still on the phone" instead of "no photo". The selfie is now processed before the save and its queue row written in the event's transaction. Events without a fix keep sending `geo: null` + `geoUnavailableReason`.
- **Device state with every sync:** POST /sync/push sends `deviceState` {outboxPending, mediaPending, mediaFailed, locationPermission, gpsOn, batteryOptimized}; GET /sync/pull sends the same as query parameters. Read from the outbox and photo queue, Geolocator and the battery-optimisation check (`core/sync/device_state.dart`); unknown values are left out; a failing probe never fails a sync. `X-Client` unchanged on every call.
- **Photo queue recovery:** photos that failed only for want of a network go at once when the network is back (other failures keep their backoff); on app open and resume the queue is uploaded and a selfie already on the server whose link never went (app closed in between) is linked again (last 3 days, idempotent; the link hook also skips an event that already carries `selfieMediaId`).
- **Stuck photos under Problems:** a photo that failed 3 times in a row moves from Waiting to Problems with its reason and Retry, and counts in the Today problems banner. It is still retried on its own and never deleted. New string `mediaStuckHint` (bn/en).
- Fake API records each push's `deviceState`, each pull's query and the sync calls' X-Client.
- Tests: `test/flows/attendance_diagnostics_flow_test.dart` (selfiePending with / without photo and geo kept, deviceState on push and pull with a fake probe, the real Geolocator probe, a throwing probe, network back vs server failure backoff, relink once on app open, never deleted + stuck after 3, Problems card with Retry ≥ 48 dp and banner).

### Added (owner request 2026-11-30: ERP changes reach the phone at once; FR-M-088, ADR-M49, contract 1.56.0)
- **Contract 1.56.0** pinned (field-api main @ `dbd8e32`, PR #55, FR-ERP-010..012, ADR-074): `GET /sync/pull?fresh=true` with `erpSync`, `GET /customers/{id}?fresh=true` with `freshness`, the data-only `sync` push.
- **Pull-to-refresh brings the ERP:** pulling Home or the customer list (and the list's reload button) asks the server to read the ERP first (`fresh=true` on the first pull page only) and ends with one line: "ERP থেকে আপডেট হয়েছে · এইমাত্র", "ERP সাড়া দেয়নি, শেষ আপডেট ১০ মিনিট আগে", "ERP আপডেট চলছে …", "ERP-র তথ্য হালনাগাদ আছে …", or "ইন্টারনেট নেই …" offline. The phone's data stays usable the whole time; a slow or down ERP never fails the pull. Periodic syncs, "Sync now" and other screens never send `fresh`.
- **Home header:** "ERP আপডেট {এইমাত্র / N মিনিট আগে}" under the date, from the last fresh pull's `erpSync.lastSyncAt` (kept in `kv`, no schema change; hidden until known; TalkBack reads "ERP থেকে শেষ আপডেট: …").
- **Customer page:** pull and the reload button use `GET /customers/{id}?fresh=true` (was `POST /customers/{id}/refresh`), stored through the same `customer` handler as sync; the line says "ERP থেকে · এইমাত্র", or the age of the server's copy when the ERP did not answer.
- **Data-only push "sync":** `PushSyncTrigger` runs a normal pull (no `fresh`) for `{type: sync}` messages, at most one start per 15 s with one trailing run for a burst, and shows nothing. The FCM transport itself is not in the app yet (Firebase project, D-1); it only has to hand data messages to the trigger.
- Fake API: `erpSync` on `GET /sync/pull?fresh=true` (`erpSyncAnswer`, `freshPullCalls`), `GET /customers/{id}` with `fresh` and `freshness` (`customerFreshnessAnswer`, `customerFreshCalls`).
- Strings in bn and en. No new token, permission key, schema or table.
- Tests: `test/core/fresh_pull_test.dart` (parsing, result table, ages, the push gate with a burst), `test/flows/erp_fresh_pull_test.dart` (Home and list pull, header line ageing, ERP down / recent / busy, offline, English, no `fresh` on "Sync now" or a push). Updated: `test/flows/customer_detail_refresh_test.dart` (fresh GET, ERP and cache lines), `test/flows/pull_to_refresh_test.dart` (customer page request).

### Changed (follow-up 2026-11-30: one late rule everywhere; FR-M-087, contract 1.55.0)
- **My performance** shows the month's late with the same card and rules as the attendance screen (`MonthLateCard`, exported by the attendance barrel): "ছোট late n/3 · বড় late n/2 · কাটা যাবে x দিন" in 0.5 steps, the rule line from `rules` / settings, tap → My month on that month. The old banner (every 2 late days = 1 absent day from `attendance.lateDaysPerAbsent`) is gone; nothing shows without a late or for a user exempt from attendance.
- Removed `lateDaysPerAbsentOf` / `lateAbsencesOf` (`core/settings/duty_settings.dart`) and the string `attHubLateMonth`; the app no longer reads the deprecated setting.
- Demo / fake server: a month it has no answer for now sends a zero summary, not `summary: null` (which the app reads as "exempt from attendance", hiding the late card in the demo build).
- The daily chart's legend on My performance wraps instead of overflowing by 14 dp on a 412 dp phone (found by the new test).
- Tests: `test/flows/performance_late_test.dart` (card from the month summary and rules, server rules 4 per absent day, no card without late or when exempt, tap opens My month); the old helper lines left `test/core/duty_settings_test.dart` with the helpers.

### Added (owner request 2026-11-30: small and big late, my month; FR-M-087, ADR-M48, contract 1.55.0, schema 23)
- **Contract 1.55.0** pinned (field-api `feat/attendance-late-tiers` c6e5fde, FR-ATT-015, ADR-073; builds on 1.54.0).
- **Rule (owner):** within the grace (15 min) not late; a late under `attendance.bigLateAfterMin` (2 h) is **small**, every `attendance.smallLatesPerAbsent` (3) small lates of a month = 1 absent day; a late of 2 h or more is **big**: half duty that day (0.5 day; 2 = 1 absent day). Counting starts again every month. Replaces the "every 2 late days = 1 absent day" rule (FR-M-040). The numbers come from the settings snapshot or the month's `rules`; none are hard-coded on screen.
- **Today:** after work-in a message says "আজ ২ ঘণ্টা ১০ মিনিট late · অর্ধেক duty" / "১৮ মিনিট late"; the attendance screen shows the same line with a "ছোট late" (amber) / "বড় late" (red) badge first under the header; Me's attendance card and the duty card show it too. Worked out on the phone right after work-in, offline; once the server has the day, its `lateMin` / `lateKind` win.
- **My month** (`/attendance/month`, from the summary card on the attendance screen): the month's days, newest first, with late badges, the late in words, "অর্ধেক duty" and "এই late-এ ১ দিন অনুপস্থিত ধরা হলো" on the small late that completes a group; previous / next month. The summary card says "ছোট late ২/৩ · বড় late ১/২ · কাটা যাবে ১.৫ দিন", the totals and the rule in one line from `rules`.
- **Offline:** the days come from the phone's synced `attendance_day` rows. GET /attendance/me/month (online) stores the month's days like the sync and caches summary and rules (`kv_settings` `attendance.month.YYYY-MM`); without a cache the card is an estimate from the synced days and says so. A user exempt from attendance sees nothing and the app does not ask.
- **Schema 23:** `attendance_day.late_kind` (nullable: a day from an older server is classified from `late_min`) and `attendance_day.half_day` (false). Nothing unsynced is touched.
- `Fmt.minutesLong` / `formatDurationLong` ("২ ঘণ্টা ১০ মিনিট", "2 h 10 min").
- `tool/check_l10n.dart` now also fails on a key written twice in one arb file (a duplicate `monthTitle` silently replaced the customer page's "এ মাসে" during this work).
- Tests: `test/features/late_tiers_test.dart` (rules, kinds, month tally, the owner's example, Dhaka midnight), `test/flows/attendance_late_tiers_test.dart` (pull handler, today's estimate then the server's day, rules from settings, month online / cached / offline estimate, exempt user, hub and month screens, TalkBack label, 48 dp), `test/core/migration_test.dart` (21 → 22). Screenshots: `test/screenshots/goldens/late/` (hub and month in bn/en, light/dark, text 1.3); `09-me.png` re-rendered.

### Changed (same request)
- The attendance hub header grows with the text size: at 230 dp it cut 10 px off the buttons on duty (found by the new tests).
- The old monthly late banner and the "every 2 late days" day mark are replaced by the summary card and the small / big marks. `lateTally` is replaced by `LateMonthSummary.fromDays`; `test/features/late_tally_test.dart` by `late_tiers_test.dart`; `attendance_marks_test` expects "40 মিনিট late" and the small badge.
- **Not changed (follow-up):** the late banner on My performance (reports feature) still counts by the deprecated `attendance.lateDaysPerAbsent`; it should show `lateDeductionDays` once the performance report carries it (another feature's code, left out of this change).

### Added (owner request 2026-11-30: promise cycles, the broken list and promise history; FR-M-086, ADR-M47, contract 1.54.0, schema 22)
- **Contract 1.54.0** pinned (field-api `claude/promise-cycles-1.54.0` @ `85725ac`, FR-PRM-007, ADR-072): `promiseCycle` on customer items, detail and the sync `customer`; `GET /promises?customerId=` full history; `Promise.createdDate`; `promises.graceDays` default 0.
- **The broken list (owner rule):** a customer is in it when their latest promise was broken (nothing paid) or partly kept ("আংশিক") and they have not paid since, from any month, until they pay or make a new promise. A new promise makes them open (out of the list at once, also offline); breaking it again brings them back. Read from the phone's database (`customers.promise_state` / `promise_cycle_json`), offline. One provider feeds every count, so they always agree.
- **Home:** the "ভাঙা প্রতিশ্রুতি" filter chip and the broken-promises card use the new rule (were: broken promises without a follow-up); the summary card has a "ভাঙা promise N" line under the three counts that picks the filter; the card shows the count, each customer's marker, who took the promise and "সব দেখুন".
- **Quick actions:** a new **Promise** button leads the grid (order 5, amber, red badge = broken + partial). The grid stays at nine: **ছুটি (Leave) moved to the bench** (it fills in when a module is off; still in Me). No row or column repeats a tone.
- **Promise screen** (`/promises`): tabs ভাঙা · আজ · আসছে · সব with counts. Broken rows: newest break first, days since broken, "×N" breaks, who made the promise, paid of promised for a partial. A row opens the customer. Pull down syncs.
- **Customer page:** a "Promise-এর ইতিহাস" section (new extension point `FeatureManifest.customerSections`): this month in one line ("এই মাসে ৩ promise · ১ ভাঙা · ১ আংশিক"; zeros once the stored month is past), the marker and the latest three promises the phone knows; "সব দেখুন" opens the **full history** (`/promises/history/:customerId`): `GET /promises?customerId=` paged online ("আরও দেখুন"), merged with the promises on the phone (unsent ones too), so it also works offline with a banner. Each row: status icon (✅ kept, 🟠 partial, 🔴 broken, ⏳ open, cancelled, replaced), amount and promised date, ↪ attempt N, who, when made, paid towards it, note.
- **Row marker (§3.9p):** broken → red "ভেঙেছে ×N · N দিন"; partial → amber "আংশিক ৳…/৳… · N দিন"; paid this month and then a new promise → "আবার promise {date}" leads and the paid mark is drawn muted; money after the open promise → "পরিশোধ · promise খোলা" (tick + clock). The promise work mark turns red / amber for broken / partial. No misleading green. Days since broken grow offline from `brokenDate`.
- **Schema 22:** `customers.promise_cycle_json` (nullable) and `customers.promise_state` (default `none`), index `idx_customers_promise_state`. No forced resync; nothing unsynced is touched. A collection saved on the phone resolves a broken cycle (a partial one once the amount is reached) until the server answers.
- Fake API: demo cycles (c-1001…c-1005 open, c-1013 broken ×2, c-1017 partial); `breakPromise` also sends the customer's cycle; `setPromiseCycle`, `addServerPromise`, `GET /promises?customerId=` (paged, 404 out of scope).
- Strings in bn and en (the owner's own words: "ভাঙা", "আংশিক", "আবার promise", "সব দেখুন"). No new token, no new permission key (`promise.view`).
- Tests: `test/features/promise_cycle_test.dart` (rules, marker table, muted money, local moves, Dhaka month and midnight, upsert of an older server, history merge), `test/flows/promise_cycles_flow_test.dart` (Home counts, button and badge, Promise screen tabs and rows, offline new promise, customer section, full history online and offline, markers), `test/core/migration_test.dart` (21 → 22; older files lack the v22 columns), `test/flows/pull_to_refresh_test.dart` (two new screens). Updated: `test/flows/home_v2_test.dart` (grid order; the filter test settles the demo's broken promises to keep its empty-filter check), `test/flows/promise_follow_up_test.dart` (the card now lists every broken customer), `test/features/home_work_test.dart`; `test/flows/tracking_token_flow_test.dart` now waits (up to 2 s) for the native hand-over instead of one fixed 50 ms pause, which failed about 1 run in 6 with this change's longer bootstrap (no assertion changed). Screenshots: new `test/screenshots/goldens/promises/`; the others re-rendered (Home grid, demo broken customers).

### Changed (same request)
- `homeWorkOf` no longer takes `brokenPromiseCustomerIds`; Home's broken list comes from the customers' cycles. `PromiseFollowUpButton` also takes a `customerId` (the sheet finds the broken promise itself).

### Added (owner request 2026-11-26: returned invoices shown, never counted; FR-M-085, ADR-M46, contract 1.53.0, tokens v1.4, schema 21)
- **Contract 1.53.0** pinned (field-api PR #52, FR-CUS-024, ADR-071 amends ADR-068).
- **Stored apart:** every `customer` upsert (pull and bootstrap) replaces the counted plans with `plans` and the returned ones with `returnedPlans`, in a new table `returned_plans` with their payments. The 1.50 `returnedPlanIds` rule now applies to counted plans only and runs first, so it never deletes a returned plan just stored. An older server that omits `returnedPlans` keeps the stored ones.
- **Never counted:** returned plans and payments with `returned: true` are in no total, due or overdue, invoice count, Home filter or count, badge, KPI, Collect picker or collect action, and give no "paid this month" mark (new `erp_payments.returned`). Totals come from the server's numbers, which already leave them out.
- **Customer page:** a "ফেরত চালান / Returned invoices" section with the Returned chip and each invoice's payments, no collect action; the header and the timeline mark them.
- **Lists:** the "ফেরত পণ্যের customer" marker (status colour + icon + label) on Home rows, the Customers list and its search results, the Collect picker, the Map list and pins when `returnedInvoiceCount` > 0. When `onlyReturned`, the row, pin or hit does not open and offers no Collect or arrow; it is never hidden.
- **Search:** a returned invoice number finds its customer again; the hit carries the marker.
- **Tokens v1.4:** `status.returned` (light `#0F766E`/`#E3F5F2`, dark `#2DD4BF`/`#0B2624`) in `StatusColors`, `docs/design-tokens.json` and design guide §2. **admin-web needs the same token.**
- **Schema 21:** `returned_plans`, `customers.returned_invoice_count` (0), `customers.only_returned` (false), `erp_payments.returned` (false). No forced resync. Nothing unsynced is touched.
- Fake API: `returnInvoice` sends the 1.53 shape; new `addInvoice` for tests.
- Tests: `test/features/returned_visible_test.dart`, `test/flows/returned_visible_flow_test.dart`, `test/core/migration_test.dart` (20 → 21, older files now lack the v21 additions), `test/core/theme/tokens_test.dart` (v1.4, contrast). `test/flows/returned_invoice_flow_test.dart` now expects the returned number to be found (1.53 behaviour). Screenshots: `test/screenshots/goldens/returned/` (Customers list and customer page in bn/en light/dark, Map list at text 1.3).

### Added (owner request 2026-11-26: Home filters, quick actions, Home and Settings v2; FR-M-082, FR-M-083, FR-M-084, ADR-M45)
- **Home filters (FR-M-082):** a row of single-choice chips with counts at the top of the work list, pinned under the top bar: সব · আজ প্রতিশ্রুতি · আজ দেয় · বকেয়া ¦ খারাপ ট্যাগ · ভাঙা প্রতিশ্রুতি (the last only when promises are on). A chip shows **only** its list, all of it (Overdue is no longer cut at 8), as lazy rows; সব keeps the three sections. A chip's number is its section's number and the summary card's. The choice is kept for the session (not stored). The picked chip is always brought into sight.
- **Whose customers:** a field staff member sees their own and unassigned customers, as before; a branch manager, area manager, viewer or super admin sees everyone in the branch(es) the server gave them. Both follow the branch picked in the top bar. Read from the phone's database, offline; no API change.
- **Quick actions (FR-M-083):** one card with a 3 × 3 grid of equal cells in place of the three tiles: উপস্থিতি, আজকের কাজ, হাতে নগদ, আমার কাজ, নোটিশ, আমার অনুরোধ, সম্ভাব্য গ্রাহক, পারফরম্যান্স, ছুটি; leaderboard, co-work, handovers and the sync centre fill in when a module is off. Each icon sits in a tonal circle (`action.*`, five tones); count badges for open tasks, unread notices and news on requests; attendance keeps its done / still-to-give mark. Flags and permissions decide what is there; the grid shows 9, 6 or 3 cells, always full rows.
- **Home order:** alerts (tracking not running, must-read notice, sync problems, tasks, receipts low, handover, cash limit) now come before the shortcuts; feature cards (co-work, visit suggestion, broken promises) after them. Nothing was removed.
- **Settings v2 (FR-M-084):** six titled groups (Account, Work, Location & battery, Display & language, Privacy, Help & about) of uniform rows: icon, title, one-line hint, current value. Language, digits and theme open a sheet of radio rows and apply at once; high contrast is a switch. New rows: sync centre with its state, holidays and shift with the duty hours, location tracking (on / off) and the phone-brand battery guide, server (demo / live). Sign-out keeps its guard. No pull to refresh here, as before.
- **Extension points:** `FeatureManifest.quickActions` (`QuickActionDef`), `FeatureManifest.settingsRows` (`SettingsRowDef`, by `SettingsSection`) and `TodayCardDef.alert`. Home and Settings import no other feature's screens.
- New strings in bn and en (filters, grid, settings sections, hints, roles). No schema change, no contract change, no new permission key.
- Tests: `test/features/home_work_test.dart` (groups, counts, scope, grid sizes), `test/flows/home_v2_test.dart` (counts equal sections and summary card, a filter shows only its list, kept for the session, "N more", empty filter, module off, the picked chip in sight on a 360 dp phone, grid cells, badges, flags), `test/flows/settings_v2_test.dart` (sections, values, choices apply at once, a module that is off leaves no row; sign-out refused while a collection is unsent, and the collection stays). Screenshots: all of `test/screenshots/goldens/` re-rendered; new `goldens/settings/` and `goldens/tags/`; before pictures in `docs/screenshots/home-settings-v2-before/`.

### Changed (same request)
- A count in the summary card and the "আরও N জন" button pick that filter on Home and bring the list up; they no longer jump to a section or to the Customers tab.
- `TodayScreen` no longer takes `onSeeOverdue`.
- `test/flows/attendance_required_test.dart` scrolls to the grid before it looks for the attendance cell (the shortcuts sit under the alerts now).
- Screenshot helpers let real time pass after the last picture, so a stream combined from two (customer timeline sources) can let go of both: "30 customer invoice" failed on a pending timer before this.

### Added (owner request 2026-11-26: bad-tag customers stand out; FR-M-081, ADR-M44, tokens v1.3, schema 20)
- **Frame and chip by tag reason:** a customer whose tag is set with severity bad or legal gets a frame in the reason's colour with an icon-and-word chip on the frame, on Home rows, the Customers list and its search results, the Collect picker, the Map list and sheets, and the customer page header. Kinds: পলাতক / absconded (strongest: 2 dp, filled chip), আইনি ব্যবস্থা / legal severity, দিতে অস্বীকার, প্রতারণার সন্দেহ, বারবার কথা রাখেননি, দীর্ঘদিন বকেয়া, and খারাপ ট্যাগ for `other` or a reason code the app does not know. A missing severity counts as bad; a `watch` tag keeps the plain badge.
- **Runaway visits:** a customer whose latest visit on the phone says `runaway` (own or a colleague's), with no later visit or collection, is shown like absconded; the customer page says why.
- **Tag sheet:** each reason is a 56 dp option with its swatch and colour; a live line previews the chip the row will get for the chosen level and reason; the reason code is saved with the tag at once.
- **Tokens v1.3:** `status.tag.*` (7 kinds) and `action.*` (5 tones, for the coming Home grid) in `core/theme/tag_colors.dart`, `docs/design-tokens.json` and design guide §2; new `test/core/theme/tokens_test.dart` compares every Dart token with the JSON and checks AA contrast in light, high-contrast and dark. admin-web needs the same two groups.
- **Schema 20:** `customers.tag_reason_code` (nullable). The pull stores `Tag.reasonCode`; the migration fills tags this phone set from its own `tag_events`, offline; nothing unsynced is touched. Tags set by others show the generic colour until that customer is next sent (ADR-M44, open point).
- The customers query also reads each customer's newest visit (own and colleagues', indexed, read only).
- Design plan for the whole request: `docs/design/home-settings-v2.md`.
- Tests: `test/features/bad_tag_test.dart` (rule), `test/core/migration_test.dart` (19 → 20), `test/flows/bad_tag_rows_test.dart` (rows, header, tag sheet, saved code), `test/core/theme/tokens_test.dart`. Screenshots: `test/screenshots/goldens/tags/` (Home with the Bad tag filter in bn light / dark and en 360 dp at 1.3, the Customers list, the Map list, the customer header, the tag sheet); the tags are written into the test's own database, the sample data is unchanged.

### Changed (owner request 2026-11-26: invoices returned in the ERP are not shown; FR-M-080, master FR-CUS-023, ADR-M43, contract 1.50.0)
- **Contract 1.50.0** pinned (merged from `claude/contract-1-50`): returned invoices are left out of `plans`, invoice counts, search and the sync `customer` item; new `CustomerDetail.returnedPlanIds` lists the ids a device should delete.
- **Customer pull** (pull and bootstrap): plans whose `erpPlanId` is in `returnedPlanIds` are deleted with their schedule lines, and the customer's `search_text` is rebuilt so the invoice number no longer finds them (also for another customer that held such a plan). From a ≥1.50 server (`returnedPlanIds` present) `plans: []` clears the stored plans; an older server's pull with no plans (missing or empty) keeps them as before. A replacing pull also removes the schedule lines of plans no longer in the list.
- The customer is never deleted for this. Collections, outbox items (pending/failed) and photos that name a returned plan stay (CLAUDE.md §2.3); an offline collection still goes up and becomes a `PLAN_CLOSED` conflict in Problems. No schema change, no resync.
- `AppDatabase.reindexCustomerSearch(only:)` rebuilds the search text of the given customers only.
- Fake API: `returnInvoice(customerId, erpPlanId)` and a `PLAN_CLOSED` conflict for a collection against a returned plan.
- Tests: `test/features/returned_invoices_test.dart` (returned plan removed with its schedule, customer and unsynced collections kept, `plans: []` from 1.50 clears, older server keeps, search no longer finds the invoice number), `test/flows/returned_invoice_flow_test.dart` (offline collection → returned on the server → pull → `PLAN_CLOSED` in Problems).

### Added (owner request 2026-11-26: find a customer by invoice or mobile number; FR-M-076, ADR-M39, schema 19)
- **Customer search finds invoice numbers:** every invoice number of the customer's plans (all kinds, open or closed) is in `customers.search_text`, normalised like the rest, so "S-24052", "s24052", "24052" and "২৪০৫২" find the customer. A pull without `plans` keeps the numbers of the plans already on the phone; a pull with plans replaces them.
- **Mobile numbers typed with spaces match:** "01712 345678", "0171-2345678" and "০১৭১২ ৩৪৫৬৭৮" find 01712345678. `search_text` now holds two lines, the normalised words and the same with no spaces; a query matches the words or, with its spaces removed, the space-free line. Built once when the row is written, so a keystroke over ~3000 customers is two `contains` per row. The collect customer picker uses the same match.
- **Schema 19:** one migration step rebuilds `search_text` of every customer from the `customers` and `plans` tables already on the phone (names, code, ERP and added phone numbers, address, invoice numbers), offline. Only that column changes; outbox, collections, media queue and pending numbers are not touched. Migration test from 18 (and every older schema).
- Search text helpers moved to `lib/core/text/search_text.dart` (`normalizeSearch`, `customerSearchText`, `addToSearchText`, `SearchQuery`), shared by the pull handler and the migration.
- Search hint: "নাম, কোড, মোবাইল বা ইনভয়েস নম্বর" / "Name, code, mobile or invoice no.".
- Tests: `test/features/customer_search_test.dart` (invoice with and without the dash, a closed plan's invoice, mobile with spaces, Bangla digits, plans kept / replaced, re-index of an old row keeping a pending number), `test/core/migration_test.dart`.

### Changed (owner request 2026-11-26: Home redesign; FR-M-004/005, ADR-M41, tokens v1.2)
- **Home** keeps everything (greeting, duty card, collapsible collected card with the "বিস্তারিত" pill, quick actions, feature cards, promised / due / overdue sections with work rows and Collect, cash warning, broken promises without follow-up) in a clearer hierarchy: a **header** (greeting that wraps instead of being cut, date, sync chip) and a **summary card** — today's collection, target line, a 10 dp bar with "N% পূরণ", and three **KPI tiles** (প্রতিশ্রুতি / আজ দেয় / বকেয়া) in their status colours that scroll to their section (0 shows neutral). Details open in an inner panel.
- One card style (surface, 16 dp corners, hairline border, soft shadow in light mode), 16 / 12 / 32 dp rhythm; quick tiles of one height with a tonal icon; banners use the same corner. A "আজকের কাজের তালিকা" title over the sections; each section header has a toned icon, title and count pill; "N more" is an outlined button.
- **Loading** shows three skeleton work rows (no spinner); empty and error states sit in the same card style. Works at 360 dp and 1.3 text in bn and en, light and dark.
- **Tokens v1.2:** new `shadow.sm` / `shadow.md` (`Shadows` in `core/theme/tokens.dart`, `docs/design-tokens.json`); light only. admin-web shares tokens v1.x and needs the same group (design guide §2).
- Screenshots: `test/screenshots/home_test.dart` → `test/screenshots/goldens/home/` (bn/en × light/dark, full page, 360 dp, 1.3 text, start of day); the before set is in `docs/screenshots/home-before/`. Shared screenshot set-up in `test/screenshots/shot_helpers.dart`.
- l10n: `homeKpiPromised`, `homeKpiDue`, `homeKpiOverdue`, `homeKpiLabel`, `homeWorkListTitle`, `homeWorkListBody`, `homeLoading`, `homeTargetPct`.

### Added (owner request 2026-11-26: pull to refresh everywhere it makes sense; FR-M-079, ADR-M42)
- Audit of every screen and route (`docs/pull-to-refresh-audit.md`). **Added** on Me, Sync centre, Alerts, Today's work, Attendance hub, Receipt, Handovers, Notices, Notice detail, Prospects, Requests, Request detail, Tasks, Task detail and the new background set-up (`syncNow`, or the screen's own read); **already had** Today, Customers, Customer detail, Leave, Work calendar, Cash in hand, Co-work, Performance, Leaderboard (explicit always-scrollable physics added; Leave and Work calendar now wait for the refetch); **not needed** on forms, the collect flow, work-in/out, map, map pin, place move, visit, camera, Settings (local only), OEM guide and the sign-in gates.
- Scrollables use `AlwaysScrollableScrollPhysics`; empty and "not on this phone" states are pullable (`PullableFill`). Shared helper `lib/core/ui/refreshable.dart` (`PullToRefresh`, `syncNowFromPull`).
- Fake API `requestLog`. Test `test/flows/pull_to_refresh_test.dart`: table-driven over every refreshable route — the indicator exists, nothing is fetched until pulled, then the refresh reaches the fake server; real flings on an empty and a short page.
- Goldens re-rendered for the Home redesign and the banner corner.

### Fixed (owner report 2026-11-26: live location froze ~15 min after the app was closed; FR-M-077, ADR-M40, contract 1.49.0)
- The native `LocationTrackingService` now uploads with a **points-only tracking token** (`POST /location/tracking-token`, ≈ 24 h, bound to the device) instead of the 15-minute access token. Dart gets it at duty start, renews it on app open / resume when it expires within 12 h or the server refused it, and passes it with its expiry through `storeTrackingCredentials`; it is cleared on both sides (`clearTrackingCredentials`, keystore) at duty end and logout, so none exists off duty.
- On 401/403 or an expired token the service keeps every point buffered (as before) and its notification turns amber with "লাইভ লোকেশন পাঠানো যাচ্ছে না। অ্যাপটি একবার খুলুন।" (localized, handed over with the token); the next successful upload clears it.
- The tracker waits for today's attendance to load before deciding, so opening the app no longer stops the native service for a moment.
- **Contract 1.49.0** pinned (copy merged from `claude/contract-1-49`): `POST /location/tracking-token` (`issueTrackingToken`, no body, 200 `TrackingToken { token: trk_…, expiresAt }`, every call rotates), and POST /location/points accepts `Authorization: Tracking <token>` — the scheme the native service now sends. `FieldApi.trackingToken`; the fake API issues rotating `trk_` tokens and records them.

### Added (owner request 2026-11-26: background tracking on Android brands; FR-M-078)
- **Background set-up** screen (`/location/background-setup`): why it is needed; 1. ignore battery optimisation (Android's dialog, status pill); 2. the detected brand's (Xiaomi/Redmi/POCO, Oppo/Realme, Vivo/iQOO, Samsung, Huawei/Honor, OnePlus, other) autostart / background steps with a deep link to its settings screen; 3. what runs right now. Pull to read the phone again.
- **On-duty health line**: first on Today (and in the Me tracking card) while on duty and tracking is not running (danger), the token was refused (warning, renewed automatically) or battery optimisation is on (warning); a tap opens the set-up. Never shown off duty. The Me tracking card has a "ব্যাকগ্রাউন্ড সেটআপ" button.
- Native channel: `isTrackingAuthFailed`, `manufacturer`, `clearTrackingCredentials`.
- Tests: `test/flows/tracking_token_flow_test.dart` (duty start, 12 h renewal, refused token, offline keeps the old token, duty end and logout clear, rules, brand mapping), `test/flows/tracking_health_ui_test.dart` (danger and warning lines, set-up screen, nothing off duty).

### Added (owner request 2026-11-24: staff requests, reports and complaints; FR-M-075, ADR-M38, contract 1.48.0, schema 18)
- **New feature `requests`** (flag `module.requests`, permission `request.create`, registered in `lib/app/features.dart`): staff report, tell or ask the office in a traceable way.
  - **New request form** (Me → **আমার অনুরোধ** → "নতুন অনুরোধ", and **"অফিসকে জানান / Tell the office"** on the customer page with the customer filled in and removable): type (অনুরোধ, রিপোর্ট, জানানো, অভিযোগ), who it goes to as two clear choices — **"এরিয়া ম্যানেজারকে"** (`normal`) or **"সুপার অ্যাডমিনকে — খুব জরুরি"** (`important`) —, subject (≤ 160) and details (≤ 4000, sent as `body`), up to 5 **camera-only** photos (existing media queue, watermarked, kind `visit_photo` because 1.48.0 adds no request kind; no gallery). Errors in words; 48 dp targets.
  - **Offline-first:** saved at once and queued as the `request` mutation with its UUIDv7 clientId (never regenerated). With photos the mutation is saved `held` and goes with `photoMediaIds` once every photo is on the server (media owner hook `request`); a photo that cannot upload keeps it held and visible, never sent without it, never deleted.
  - **List:** "আমাকে দেওয়া হয়েছে / Assigned to me" (items the office forwarded or assigned to me, open first) and "আমার পাঠানো / Sent by me" with **খোলা / সমাধান হয়েছে** filter chips; each row shows a status chip (icon + colour + word; waiting to send and refused first), type, recipient, customer, time and "নতুন আপডেট".
  - **Detail:** the whole timeline (1.48.0 `timeline`: sent, forwarded to a queue or a person, assigned, comments, status changes, resolved with the note, reopened, closed) with who and when; where it is now (the person, or the area manager / super admin queue) and the resolution note. **Comments** are saved at once and sent as the `request_comment` mutation (`requestId`, or `requestClientId` with `dependsOn` while the request is unsent), shown "waiting to send" until the server's timeline holds the same clientId; none on a refused or closed request (a resolved one still takes them, as the server does).
  - **Reopen:** on my own resolved or closed request, "আবার খুলুন / Reopen" asks for a reason (required, ≤ 1000) and calls `POST /requests/{id}/reopen` — **online only** (1.48.0 has no sync mutation for it, ADR-M08); offline it says so and nothing changes; the answer is stored like a pull.
  - **Notifications:** a step by someone else after I last opened the request (forwarded, assigned, comment, resolved, reopened) is an alert behind the bell (existing `alertSources` flow): "আপনার অনুরোধে আপডেট / নতুন মন্তব্য / সমাধান হয়েছে / আপনাকে দেওয়া হয়েছে", opening it clears it; my own steps are never news. The Me entry shows the count.
  - Refusals stay visible with their reason in words (and in Problems as "other"); a pull never deletes a request with something of mine unsent.
- **Schema 18:** tables `staff_requests` and `request_comments` plus index `idx_staff_requests_created`, created only when missing; migration test from 17 (and every older schema through the drop chain).
- **Contract 1.48.0** (copy merged from `claude/contract-1-48`, field-api main 360ce85): `request` (`RequestCreate`) and `request_comment` added to `SyncMutation.entities`; pull entity `request` (`Request` with `timeline`, `currentQueue`, `level`, `assignee`; a request no longer given to me arrives as a delete, which never removes anything of mine unsent); `FieldApi.reopenRequest`; `Perm.requestCreate`. Statuses `open`, `in_progress`, `forwarded`, `resolved`, `closed`, `reopened`; unknown types, statuses and timeline kinds are shown as their key.
- Fake API like field-api 1.48.0: strict `RequestCreate` (photos must be uploaded first), replay by clientId, comments by `requestId` or `requestClientId`, REQUEST_CLOSED, `POST /requests/{id}/reopen` (REQUEST_OPEN, note required); office hooks `forwardRequest` (queue or person), `assignRequest` (`in_progress`), `commentOnRequest`, `resolveRequest`, `closeRequest`, `addRequestForMe`, `refuseRequests`; `module.requests` on in the demo.
- Tests: `test/features/requests_rules_test.dart` (rules, payload, timeline merge, news, given-to-me, comment rules), `test/flows/requests_flow_test.dart` (offline create + comment sent once in order, photos held then sent with ids, photo failure keeps it held, office forward/comment/resolve/close on timeline and bell, reopen online only, given to me, refused, no delete while unsent; screens in bn and en at 1.3 text scale, customer page prefill, reopen dialog, flag/permission gate), `test/core/migration_test.dart`.

### Fixed (owner report 2026-11-24: "account blocked" until the office approved the phone; FR-M-074, ADR-M37, ADR-M25 amendment)
- **Login refusals have their own words** instead of all reading "Account locked. Contact your branch manager.", read from the server's problem `code`:
  - 403 `DEVICE_NOT_APPROVED`: "এই ফোনটি নতুন। অনুমোদনের অনুরোধ অফিসে পাঠানো হয়েছে। ম্যানেজার অনুমোদন দিলে আবার লগইন করুন।" as an info banner (not an error) with an "আবার চেষ্টা / Try again" button (48 dp).
  - 423 `ACCOUNT_LOCKED`: "অনেকবার ভুল পাসওয়ার্ড। <time> এর পর আবার চেষ্টা করুন।" with `details.until` in Dhaka time via `core/format` (date added when it is not today; "a little later" without a time).
  - Another user's unsynced data on the phone: its own message telling that user to sign in and send it (nothing deleted).
  - Any other 403: "Can't sign in (code: …)".
- **Contract 1.47.0** (copy merged from field-api main): 423 `details.scope: ip` reads "এই নেটওয়ার্ক থেকে অনেকবার ভুল চেষ্টা হয়েছে। <time> এর পর আবার চেষ্টা করুন।" (the network is locked, not the account); `details.retryAfterSec` gives the time when `until` is missing; 403 `details.pendingDeviceId` is shown as "অনুরোধ নম্বর / Request number" under the banner, so the office can find the request (a retry keeps the same pending request).
- `LoginError` gains `deviceNotApproved`, `otherUserUnsynced`, `forbidden`; `LoginFailure` carries `code` and `until`. l10n: `loginErrorLocked` now takes `{time}`; new `loginErrorLockedNoTime`, `loginErrorLockedIp`, `loginErrorLockedIpNoTime`, `loginDeviceRequestId`, `loginDeviceNotApproved`, `loginRetry`, `loginErrorOtherUserUnsynced`, `loginErrorForbidden`.
- **Device id (FR-M-060, ADR-M25):** unchanged behaviour, moved into `DeviceIdentity.resolveDeviceId` so it is tested: a reinstall with the same ANDROID_ID gives the same id; an update keeps the stored id. **Known one-time case:** a phone that ran a build from before ADR-M25 (random id) and is then uninstalled and reinstalled with a newer build needs one approval; after that, reinstalls keep the id as long as the release signing key stays the same (ANDROID_ID on Android 8+ depends on the signing key, ADR-M26).
- Fake API hook `loginRefusal`. Tests: `test/features/login_errors_test.dart` (every mapping, bn/en words, Dhaka midnight, the unsynced-user case, login screen in bn and en with info state and retry, lock as danger banner, 1.47.0 details). The login widget tests unmount and dispose the container before closing the database, so teardown no longer hangs on drift stream queries left in the fake-async zone. `test/core/device_identity_test.dart`.

### Changed (contract 1.45.0/1.46.0 pinned; items FR-M-070, 072, 073 aligned)
- Contract copy `docs/contract/openapi.yaml` → **1.46.0** (field-api main, merged from `claude/contract-1-45`; 1.46.0 is additive: customer list paging). 1.45.0 also accepts an offset-less `capturedAt` (read as Asia/Dhaka); the app sends UTC anyway.
- **attendanceRequired** is top level on login, refresh, `/auth/me` and sync (permission `attendance.exempt`); the refresh answer now updates it too.
- **Promises:** the server's `followUpId` is stored (`promises.follow_up_id`, schema 17): a broken promise someone else (e.g. a colleague) already followed up is not on Home and has no follow-up action.
- **Possible customers aligned with 1.45.0:** the `prospect` mutation is `ProspectCreate` only (idempotent by clientId; numbers sent as `{number}`, stored by the server as `+8801…` and shown as `01…`; no unknown fields). Staff have **no edit once it is sent** (`PATCH /prospects/{id}` needs `prospect.manage`), so "change my own" works only while the create has never been tried: the queued payload is rewritten with the same clientId, never a second mutation. Statuses `new`, `contacted`, `converted`, `dropped`; limits name 120, phones 5, address 500, note 1000. Permissions `prospect.create` (Me entry) and `prospect.view` added to `Perm`. `module.prospects` is off by default on the server.
- Tests: `prospects_flow_test.dart` (payload shape, +880 numbers back as 01…, rewrite before sending, refused after, `dropped`), `promise_follow_up_test.dart` (followed up by someone else).

### Added (owner request 2026-11-23: possible customers; FR-M-073, ADR-M36, contract 1.45.0, schema 17)
- **New feature `prospects`** (flag `module.prospects`, registered in `lib/app/features.dart`): Me → **সম্ভাব্য গ্রাহক / Possible customers** lists every prospect on the phone with its status (নতুন, যোগাযোগ হয়েছে, গ্রাহক হয়েছেন, বাদ দেওয়া হয়েছে; unknown shown as sent), who added it and when, "waiting to be sent", and a refusal in words. **Add** opens a form: name, 1–5 mobile numbers (Bangla digits, `+880`, dashes accepted; cleaned to `01XXXXXXXXX`; repeats refused), address and note (optional), and **"এখন যেখানে আছি তা সংরক্ষণ"**, which can be turned on only while on duty (off duty it is disabled with the reason, and the service drops any fix; CLAUDE.md §2.6).
- **Offline-first:** saved at once and queued as the `prospect` mutation (`ProspectCreate`) with its UUIDv7 clientId. My own can be changed until it is sent (the queued payload is rewritten, same clientId). A refusal stays visible with its reason in words. Nothing unsent is deleted by a pull.
- **Schema 17:** table `prospects` (created only when missing) in the same v17 step; migration test.
- `prospect` added to `SyncMutation.entities` (contract 1.45.0); permissions `prospect.create` / `prospect.view`. The server keeps `module.prospects` off by default.
- Fake API: `prospect` create like field-api 1.45.0 (strict fields, numbers stored as `+8801…`, replay by clientId), `setProspectStatus` hook; `module.prospects` on in the demo. `normalizeMobile` is exported from the customers barrel.
- Tests: `prospects_flow_test.dart` (rules, offline create sent once with cleaned numbers and no location off duty, on-duty location, change before sending, none after, the office's status, Me → list → form with the disabled location switch, error in words, 48 dp save), `migration_test.dart`.

### Added (owner request 2026-11-23: follow up a broken promise; FR-M-072, ADR-M35, contract 1.45.0, schema 17)
- **"নতুন প্রতিশ্রুতি (ফলো-আপ) / New promise (follow-up)"** on a broken promise ("কথা রাখেননি") on the customer page's timeline. It opens the promise sheet titled as a follow-up, with "<date> তারিখের <amount> এর ভাঙা প্রতিশ্রুতির ফলো-আপ · চেষ্টা N". The promise is saved offline-first through the same `promise` mutation (one UUIDv7 clientId, never regenerated) with `followUpOf` = the broken promise's server id (or its clientId with `dependsOn` while unsent). A plain new promise on a customer with an unfollowed broken promise is linked the same way.
- **Chain:** every promise in a chain shows "চেষ্টা 1, 2, 3 …" on the timeline (the phone counts until the server's `attempt` arrives).
- **Home:** a "ভাঙা প্রতিশ্রুতি: ফলো-আপ করুন" card lists broken promises nobody has followed up (customer, amount, due date, the action; 48 dp), oldest due first; nothing when there are none.
- **Schema 17:** `promises.follow_up_of`, `promises.attempt` (default 1), in the same idempotent v17 step as the photo columns; migration test with a broken promise.
- `PromiseService` (Ref-based) holds the save logic so it is tested without widgets; `recordPromise` calls it. Fake API: `breakPromise(mutationId)` and the server's attempt count.
- Tests: `promise_follow_up_test.dart` (offline follow-up with the link in the outbox and once on the server, a plain promise following up, chain 1→2→3, open needs none, Home card and customer page on screen), `migration_test.dart`.

### Changed (owner request 2026-11-23: super admin gives no attendance; FR-M-070, ADR-M34, contract 1.45.0)
- The server's `attendanceRequired` (1.45.0, read from login, `/auth/me` and the sync snapshot; missing = true for older servers) is kept on the phone (`attendanceRequiredProvider`, `kv` `attendance_required`). When it is false (super admin): no duty card and no attendance tile on Home, no attendance card in Me, the attendance screen shows only "আপনার অ্যাকাউন্টে হাজিরা দিতে হয় না" (no work-in, even by a link), and today's attendance is never fetched from the server. One provider (`attendanceShownProvider`: module flag, `attendance.record`, required) decides everywhere. `MeEntryDef` gets an optional `visible` condition.
- Fake API hook `attendanceRequired` (null = not sent). Tests: `attendance_required_test.dart` (where the field may sit, older server, super admin, snapshot change, Home/Me/hub on screen, field staff unchanged).

### Added (owner request 2026-11-23: leaderboard easier to find; FR-M-071)
- While `reports.leaderboardVisibleToStaff` is on, the Me tab has its own **লিডারবোর্ড / Leaderboard** entry ("এই মাসে কে সবচেয়ে বেশি আদায় করেছেন"), besides the line in the Performance card. Off: nothing, as before. Test: `me_leaderboard_test.dart`.

### Fixed (owner report 2026-11-23: photos stayed "upload pending" and never reached the server; FR-M-069, schema 17)
- **Cause:** `POST /media/upload-url` sent `capturedAt` as `m.capturedAt.toIso8601String()`. drift reads a `DateTime` column back in **local time**, so on a phone in Dhaka this went out as `2026-11-23T16:00:00.000`: no `Z`, no offset. That is not an RFC 3339 `date-time` (contract `capturedAt: { format: date-time }`), and field-api answered **400 `VALIDATION_FAILED`** at the very first step (presign). The PUT and the confirm were never reached, the row went to `failed`, was retried with backoff and failed the same way forever: every attendance selfie, visit photo, pin photo and bank-deposit slip. The error was swallowed (`catch (_)`), so nothing on the phone said why. A test reproduces it (`test/flows/media_upload_test.dart`, "the cause"); the fake API now validates the presign like the server and the four existing photo flow tests failed against it before the fix.
- **Fix:** `capturedAt` is sent as UTC (`…Z`). Also hardened, each with a test: a relative `uploadUrl` (`/api/v1/storage/o?t=…`, field-api's own store) is resolved against the API origin instead of being glued to `/api/v1` by dio; the body is sent as bytes with `Content-Type: image/jpeg` and the exact `Content-Length`, no bearer token, 2-minute send/receive timeouts; photos upload after **every** sync that reached the server, not only after a fully successful one (one server error in a pull held every photo back); a Retry while an upload run is going is queued, not dropped.
- **Queue visible (sync centre):** every photo not yet on the server is listed with its kind (attendance photo, visit photo, deposit slip, pin photo), when it was taken, its state ("waiting to upload" / "not uploaded yet: <reason>") and, for a failed one, how many tries and when it tries again, with **Retry** on each and **Upload all now**. Reasons in words (bn/en) with the step: no connection, network too slow, file no longer on this phone, office deleted the photo (`MEDIA_DELETED`), server did not accept the details (`VALIDATION_FAILED`), upload link refused or expired (403), server did not receive the photo (confirm before upload), server not answering (5xx), else the server's code. Nothing is deleted (CLAUDE.md §2.3).
- **Schema 17:** `media_queue.last_error` (`<step>:<code>`) and `media_queue.last_attempt_at`, nullable; idempotent migration step; migration test from schema 16 with a queued failed photo.
- Fake API answers media like field-api 1.40+ (`storage: cloudinary`/`db`): presign validated (enums, size ≤ 1 MiB, lowercase hex sha256, RFC 3339 `capturedAt`), 201 with a signed `/api/v1/storage/o?t=` URL, the PUT checked against the signed type, size and sha256 (no token needed), confirm 409 `INVALID_STATE` before the bytes arrived. Test hooks `relativeUploadUrl`, `presignBodies`, `storagePuts`.
- Tests: `test/flows/media_upload_test.dart` (the cause, presign → PUT → confirm with headers, relative URL, refused upload with reason + backoff + Retry, offline, missing file, reasons in bn/en, sync-centre list with a 48 dp Retry that uploads), `migration_test.dart`.

### Fixed (owner report 2026-11-23: customer page showed the pin icon with no address; FR-M-005)
- **Cause:** the address line was shown whenever `customers.address` was not null. field-api maps a missing ERP address to `""` (`address: c.address ?? ''`), so a customer whose ERP address is blank got the pin icon with nothing beside it. The detailed address was only shown under a non-blank address.
- **Fix:** `Customer.address` is the ERP address, or the ERP detailed address when it is blank, or the area. The line is always shown. With none of them it reads "ERP তে ঠিকানা নেই / No address in the ERP". A detailed address equal to the shown one is not repeated. Test: `test/features/customer_address_test.dart`.

### Changed (owner request 2026-11-23: pages must not reload every few minutes)
- **Foreground sync every 15 minutes** (was 5) and only when the phone has a network. Saved work still goes out at once (each use case kicks a sync); network-back and pull-down still sync immediately.
- **Resume no longer syncs every time:** coming back from the camera or a call syncs only when the last good sync is 15 minutes old or failed.
- **Distance fix every 15 minutes** (was 2) while on duty. Each new fix re-sorted the near-me lists, which looked like a reload.

### Changed (owner requests 2026-11-23: customer list and Home)
- **Customer list rows use the Home row** (`CustomerWorkRow`) in four lines, with no Collect button. Line 2 also shows the invoice type label and the distance. At the right of the marks is a 40 dp tonal arrow (`OpenDetailsArrow`) that says the row opens the details. The Home rows are unchanged.
- **"আজকের আদায়" card is compact:** it shows the amount, the target and its bar. A tap opens the visit target, cash / mobile / visits and the cash meter. A "বিস্তারিত ▾ / লুকান ▴" pill (`core/ui/expand_hint.dart`) says it can be opened. The **duty card** uses the same pill in place of the bare chevron. At 130 % text the pill and the target pills shrink instead of overflowing.
- Tests: `customers_home_ui_test.dart` (arrow on list rows, no Collect in the list, card opens and closes), `customer_search_keyboard_test.dart` and `places_screens_test.dart` (130 %) updated for the new row.

### Fixed (customer reload said "Code: VALIDATION_FAILED"; owner report 2026-11-23, FR-M-063)
- **Cause:** the reload button and pull-down send `POST /api/v1/customers/{id}/refresh`, which has no request body in the contract (1.43.0: only the `id` path parameter, no query, no `requestBody`). dio's base options set `contentType: application/json` for every request, so it went out with `Content-Type: application/json`, `Content-Length: 0` and an empty body. An empty string is not a JSON document, and field-api's strict JSON parser answered 400 `VALIDATION_FAILED`. The path, the id and the (absent) query were right.
- **Fix:** `ClientHeadersInterceptor` drops the content type of a request that has no body (`lib/core/network/dio_client.dart`). This fixes every body-less POST the same way (`/auth/logout`, `/handovers/{id}/accept`, `/cowork/sessions/{id}/leave`, `/leave-requests/{id}/cancel`). Requests with a body still say JSON.
- Test: `test/core/body_less_post_test.dart` (a fake adapter that answers like the strict server; fails on the old code).

### Added (contract 1.44.0: cash sales and who did this month's work; FR-M-066, FR-M-068; schema 16)
- **Cash sales** (contract 1.44.0 `Plan.kind: cash`, now pinned): get their own label, "নগদ / Cash" (primaryContainer chip), so a row can read "১ কিস্তি · ১ নগদ". The plan card says "নগদ বিক্রি" with the sale date instead of a due date, without installments or frequency. A cash plan has no schedule; its status is `completed` when paid and `closed` while money is still owed (not "returned"). It counts on the label until cancelled, counts in the invoice total and is never open, due, overdue or collectable. The Installment and Credit chips are unchanged; cash-only customers are in "All" and are found by search. An unknown `kind` is stored as sent and treated like cash, as the contract asks. Before this change, the installment count used `kind != 'credit'` and would have counted cash sales as installments.
- **Who did this month's work, from the server:** the customer pull stores `activity` (`visitedBy`, `paidBy`, `promisedBy`, `lastVisitByName`, `lastPaidByName`, plus the list row's `lastVisitByName`) in `customers.activity_json`, and `Payment.referrerName` in `erp_payments.referrer_name`. "এই মাসে" shows the newest name with "+N" for the others. An office payer without a name reads "অফিস". Field money not yet in the ERP (`pending`) is named on the "ERP-তে অপেক্ষমাণ" line and is never added to the paid amount. Last month's activity is ignored. Without these fields (a server older than 1.44.0), the names on the phone are used as before; an office payment names its ERP referrer first.
- **Schema 16:** two nullable columns (`customers.activity_json`, `erp_payments.referrer_name`); the migration step is idempotent. Migration test from schema 15, and every older migration test now drops the new columns too.
- Contract copy `docs/contract/openapi.yaml` → **1.44.0** (field-api main). The list row's `lastVisitByName` (any month) is kept apart as `rowLastVisitByName` and is only a last fallback.
- Tests: `invoice_kinds_test.dart` (kind mapping, cash counted until cancelled, never collectable, its `closed` not "returned", unknown kind as cash, label texts, server activity first with "+N", office payer and pending, last month ignored, referrer vs collector), `work_marks_test.dart` (cash in the invoice total, never open), `migration_test.dart`.

### Added (owner requests 2026-11-23: customers and Home; FR-M-066, FR-M-067, FR-M-068)
- **Installment / credit-sale chips** on the customer list: "কিস্তি / Installment" and "বাকি বিক্রি / Credit sale" start the chip row, followed by a divider and then the status chips. One type at a time; tap it again to clear. They combine with the status chips by AND (বকেয়া + কিস্তি = overdue customers with an open installment invoice), and a customer with both kinds matches both. Every chip's number is what tapping it would show. The open invoices per kind come from `plans.kind` and are counted in the customers repository's SQL (correlated subqueries in `watchAll` / `watchOne`), never in widgets. No schema change.
- **Type label on each row** (`InvoiceKindLabel`, token chips: installment on secondaryContainer, credit on tertiaryContainer): "কিস্তি" or "বাকি" for one open invoice, counts per kind for several ("১ কিস্তি", "২ বাকি"; TalkBack "খোলা ইনভয়েস: ১ কিস্তি · ২ বাকি"). The **customer page header** shows the counts at the right of the name.
- **"এই মাসে" says who:** "ভিজিট: <name> · <date>", "পরিশোধ: <amount> · <collector>", "প্রতিশ্রুতি: <amount> · <name> · <date>", using names already on the phone: own visits and promises are the user, colleagues' come from `colleague_activities`, payments use `ErpPayment.collectorName`, promises use `createdByName`. A name the phone does not have is left out. The visitor and payment-referrer names are not in contract 1.43.0 and have been asked for in 1.44.0 (`monthPeopleProvider`, `domain/month_people.dart`).
- **Back button** on the customer page (`AppBackButton`): 48 dp tonal circle (secondaryContainer), 28 dp arrow, ink ripple on press.

### Changed (owner requests 2026-11-23)
- **Home row** (`CustomerWorkRow`) replaces the customer tile on Today, in four lines: name with only the amount at the far right; branch and the open invoices' numbers; larger work marks (32 dp, 20 dp icons) with a tonal **আদায় / Collect** button at the right (48 dp, icon and word); "N মাস M দিন বকেয়া". A row with an open promise adds "প্রতিশ্রুতি নিয়েছেন: <name>" when the maker is known.
- **No floating Collect button on Home.** Each row has its own Collect. The unused `todayCollectFab` string is removed.
- **Online / offline mark moved to the top bar** (`OnlineDot`, just left of the GPS icon, on every tab). The strip above the bottom navigation (`OnlineStrip`) is removed.
- Tests: `test/features/invoice_kinds_test.dart` (AND rules, SQL counts and invoice numbers, who-did-it rules, promise maker), `test/flows/customers_home_ui_test.dart` (Overdue + Installment, row labels and TalkBack, header counts, back button size, tonal colour and pop, Home row layout with Collect and "promised by", no FAB), `customer_list_reload_test.dart` (online mark in the top bar, left of GPS, not at the bottom).

### Changed (owner decision 2026-11-22: the office moves a place at once, offline too; FR-M-063, master FR-PLC-003, ADR-M30, contract 1.43.0)
- **"সরান / Move" for office users:** a holder of `place.manage` (super admin, branch manager; from the server snapshot, new `Perm.placeManage`) sees "সরান" instead of "সরাতে বলুন" on any place, also while a request is open. The move screen has no reason field and saves with "এখানে সরান".
- **Offline-first:** the marker moves on the phone at once and `place_edit` with `location` is queued (`PlaceService.moveNow`; contract 1.43.0, field-api ADR-055). No "waiting for the office" state; the server closes any open request. The row remembers the server's point (`moveState = moved`, `moveLat`/`moveLng`; no schema change) and a pull keeps my point while it is unsent. A place I made offline can be moved before it is sent (`placeClientId`, after the create).
- **Refusals:** the marker goes back to the server's point at once and the item is listed in **Problems** with the place name and the reason in words (`OUTSIDE_BANGLADESH`, `PLACE_DELETED`, new `MOVE_NEEDS_MANAGE`, …; bn + en). Problems now names place items "ম্যাপের জায়গা / Map place".
- **Field staff: no change** — "সরাতে বলুন" still sends a `place_move_request` that the office approves.
- Contract copy `docs/contract/openapi.yaml` → **1.43.0** (from field-api main). **Needs field-api 1.43.0** for office moves; an older server would refuse them (they come back with the reason).
- Fake API follows 1.43.0: `place_edit` with `location` (place.manage only, `MOVE_NEEDS_MANAGE`, outside Bangladesh, `PLACE_DELETED`, closes an open request, same point is a no-op, unknown fields `VALIDATION_FAILED`); `placeManager` and `officeMovesPlace` test hooks.
- Tests: `places_flow_test.dart` (moves at once offline with only a `place_edit` queued, a pull keeps my point, closes an open request, a refused second move goes back, field staff refused with `MOVE_NEEDS_MANAGE`, removed place, a place made offline), `places_screens_test.dart` ("সরান" for office users offline with the row moved and `place_edit` queued, field staff still see "সরাতে বলুন", the refusal in Problems in words).

### Fixed (bank deposits were always refused; FR-M-065, ADR-M29)
- **A bank deposit now carries a photo of its slip.** field-api refuses a bank deposit without `slipMediaId` (`SLIP_REQUIRED`), and the app never sent one, so every bank deposit ended in Problems. When **Bank** is chosen on the deposit sheet, a warning asks for the slip and **জমা দিন / Deposit** stays disabled until a photo is taken with the camera (no gallery). The photo shows on the sheet (Retake), on the confirm and as a thumbnail in the deposit history.
- **Offline-first:** the slip goes through the media queue (kind `deposit_slip`: presign, PUT, confirm) and the deposit is saved in the same transaction with its mutation `held`; the collections lock at once as before. When the slip is confirmed, the new `deposit` media hook releases the deposit with `slipMediaId` and starts a sync. A bank deposit is never sent without its slip. The existing column `deposits.slip_media_client_id` now holds the slip's media id; no schema change.
- Branch cashier and manager deposits need no slip and are unchanged (not held, no `slipMediaId`).
- If the server still answers `SLIP_REQUIRED`, Problems now says "the server got no slip photo for this bank deposit; deposit again and take a photo of the slip, or deposit to the branch cashier or the manager" (bn/en).
- New `MediaService.localBytes` reads a queued photo back for thumbnails.
- Tests: `deposit_flow_test.dart` (bank without slip is not saved; with slip it is held until the photo uploads, then sent with the server's media id; a second confirm changes nothing; cashier deposit unchanged; server `SLIP_REQUIRED` in words), `deposit_slip_sheet_test.dart` (button disabled until the photo, slip on the confirm, manager needs none, history thumbnail), `deposit_confirm_test.dart` (slip on the confirm). The deposit flow tests now wait for a background sync before closing the database.

### Changed (CI, owner decision 2026-11-22)
- **A pull request builds the APK only when it can break the Android build:** `pubspec.yaml`/`pubspec.lock`, `android/`, `config/`, the workflows or build config (new `changes` job, plain `git diff`, no third-party action). Other pull requests run the tests only, about 8 minutes faster; a skipped `apk` job counts as passed.
- **Main always builds the APK** and publishes the numbered test release, as before. New **"Run workflow" button** (`workflow_dispatch`) builds an APK from any branch on demand (published as a release when run on main). The release-key guard is unchanged.

### Changed (owner decisions 2026-11-22: places on every map, Google-Maps-style zoom, all branches, Galachipa default; FR-M-063, ADR-M28, contract 1.42.0)
- **Places show on every map:** the customer map, the **pin-setting screen** (set/move a customer's pin) and the place-move screen. On the pin screen they are landmarks for reference only: not tappable, a tap still moves the pin. The `mapLayers` extension point now serves every map: `MapLayerDef.layer` gets a `MapLayerMode` (`interactive` | `reference`), and maps list the layers through the new `mapLayersProvider` (`lib/core/map/map_defaults.dart`, flag + permission), so customers never import places.
- **Marker by zoom** (`placeIconMinZoom` = 13, `placeLabelMinZoom` = 16 in `places_ui.dart`): below 13 no places at all; 13–15.9 only a small **24 dp rounded square** with the kind's icon; 16 and up the square with the name next to it. Replaces the 40 dp round marker whose name was always shown. Where tappable the target stays 48 dp.
- **No branch on a new place:** the add-place sheet never had a branch field; a new place is now also saved on the phone without a branch, and the `place` mutation sends no `branchId` (contract 1.42.0: optional on create, lists and pulls return all branches' places). All staff see all places.
- **Default map centre: Galachipa upazila, Patuakhali** (22.164, 90.426, zoom 12) — `defaultMapCenter` / `defaultMapZoom`, used by the customer map (when there is no GPS fix and no pinned customer) and the pin screen (when the customer has no pin and the phone no fix). Was Barishal at zoom 14 in two separate constants.
- Tests: `test/features/place_marker_zoom_test.dart` (thresholds; zoom 12 nothing, 14 icon only with a 20–24 dp square and 48 dp target, 17 icon + name, dark; reference mode not tappable; 130 % text), `map_pin_screen_test.dart` (places on the pin screen, name shown, tap goes to the map), `places_screens_test.dart` updated for the zoom rule.
- Contract copy `docs/contract/openapi.yaml` pinned to **field-api 1.42.0** (ADR-054: `branchId` on create is ignored; list, pull and bootstrap return every branch's places; phones from before 1.42.0 get a one-time 410 `CURSOR_EXPIRED` resync, which the sync engine already handles). Screenshot goldens 07/14/16 are not re-rendered here (rendered in CI on Linux; review the diff).

### Fixed (office users' pins; master FR-CUS-020, contract 1.39.0)
- **An office user's pin is set at once, and the app now says so.** Since field-api 1.39.0 a user who holds `customer.location.approve` for the branch (super admin, branch manager) sets a customer pin directly, whatever `customers.staffPinApproval` says and whether or not the customer had a pin. The pin screen used only the policy, so such users saw "Send for approval" and "waiting for manager approval". Now, when the server snapshot holds that key (`canApprovePinsProvider`, via `accessProvider`/`Perm.customerLocationApprove`): the button is "পিন বসান / Set pin", the snackbar is `pinSentApplied`, the note is the new `pinWillApplyApprover` ("You can approve pins: the pin is set as soon as it is sent") instead of "A manager checks the new pin", and the customer line shows `pinApplyWhenSent` while the pin is unsent. A mocked phone location still waits, as on the server. Field staff see no change.
- The push result `approved` already marks the proposal approved, which removes the waiting line; now covered by a test.
- Fake API follows 1.39.0 (`pinApprover`). Tests: `pin_rules_test.dart` (approver vs field staff), `pin_correction_flow_test.dart` (approver moves a pin under `always` → approved, nothing left waiting; field staff → pending), `map_pin_screen_test.dart` (approver and field staff button, note and snackbar).

### Added (owner request 2026-11-22: names on the map; master FR-PLC-001..006, FR-M-063, ADR-M27, contract 1.38.0, schema 15)
- **Places on the map.** OpenStreetMap has few names here, so staff put their own: **long-press the map** → a sheet asks the name (required, ≤ 60), the kind (ten chips with an icon: দোকান, বাজার, মসজিদ, স্কুল, ব্যাংক, হাসপাতাল, বাস স্ট্যান্ড, অফিস, চিহ্ন, অন্যান্য) and an optional note (≤ 200). The place shows at once, **with its name always written next to its icon**; everyone of the branch gets it on their next sync.
- **Tap a place:** what it is, the note, who added it ("আপনি এই জায়গাটি যোগ করেছেন" for my own), "saved on the phone" while unsent, a move waiting for the office, the office's last decision with its reason, and a refusal in words. **Edit** only for places I added; **Ask to move** (সরাতে বলুন) for any place: the map moves under a fixed pin, the distance is shown, optional reason, "Send to the office". The marker stays where it is until the office approves; one request at a time (warning-coloured marker while it waits).
- **Offline-first:** new table `map_places` (schema 15); outbox kinds `place`, `place_edit`, `place_move_request`. A change or move of a place not sent yet names it by my `placeClientId` and waits for its create (`dependsOn`); the server id comes back with the push result and the next pull matches the row by clientId, so the place keeps its local id. Pull entity `place` (bootstrap snapshot = the branch's places); a removed place leaves the phone unless something of mine for it is still unsent. Refusals (`NOT_OWNER`, `MOVE_PENDING`, `MOVE_TOO_SHORT`, `OUTSIDE_BANGLADESH`) stay on the place with their reason.
- New extension point `mapLayers` (`MapLayerDef`): a feature draws a layer on the customer map and may take the map's long-press; the map screen renders layers by flag and permission. Feature `places` behind flag `module.places`, permissions `place.view`, `place.create`.
- Fixed on the map screen (found by the new widget tests): the map/list toggle and the sync chip overflowed by 88 px on a 412 dp phone (they now wrap), and the "N without location" chip overflowed at 130 % text.
- Fake API follows 1.38.0 (place mutations and their refusals, `addPlace`, `decidePlaceMove`, `deletePlace`).
- Tests: `places_flow_test.dart` (offline create + edit before sending, server id back, move request → reject with reason → approve, refusals, unsent work survives a removal), `places_screens_test.dart` (labels, long-press sheet with validation, own vs colleague's actions, 48 dp markers, move screen, 130 % text), migration test from schema 14.
- Contract copy `docs/contract/openapi.yaml` stays at **1.41.0** (from main; it includes the 1.38.0 places part). **Needs field-api 1.38.0 or later** and `module.places` turned on by the owner; with the flag off nothing shows.

### Added (owner request 2026-11-22: visit outcome "Runaway"; FR-M-064, master FR-VIS-006, contract 1.41.0)
- **New visit outcome "পলাতক / Runaway"** (the customer has absconded) in the visit outcome picker, after "Customer died". Its label and running-person icon (`directions_run_rounded`) show wherever a visit outcome is shown: the customer timeline, Today's Work and other staff's activity.
- Sent as `outcome: runaway` in the `visit` mutation (and accepted by `visit_checkout`'s optional `outcome`); field-api adds `runaway` to `VisitOutcome` in contract 1.41.0. The local `visits.outcome` and `colleague_activities.outcome` columns are plain text, so no schema change. An older server refuses the value and the visit stays in Problems until field-api 1.41.0 is live.
- A visit outcome the app does not know yet now shows as its code instead of "Other" (contract 1.41.0 rule for clients).
- Contract pinned at field-api 1.41.0 (`docs/contract/openapi.yaml`).
- Tests: `test/features/visit_outcome_test.dart` (in the picker, bn/en labels, own icon, unknown value shown as its code).

### Fixed (owner report 2026-11-22: customer search under the keyboard; branch names too big)
- **Customer search with the keyboard open:** a large blank band covered the filtered customers. Cause: the app shell (`lib/app/shell.dart`) rebuilt the tabs' `MediaQuery` from its own context, above its `Scaffold`, which put the keyboard inset back after the shell had already made room for it, so each tab's `Scaffold` shrank for the keyboard a second time. The shell now reads the `MediaQuery` inside its body (a `Builder`), so the list fills the space between the search field and the keyboard and scrolls. This applies to every tab.
- **Branch picker in the top bar:** branch names use `labelMedium` (was `titleSmall`), one line with "…" when long; picker rows keep the 48 dp target (`Sizes.minTarget`).
- Test: `test/flows/customer_search_keyboard_test.dart` (keyboard open via `tester.view.viewInsets`: a filtered row lies below the field, above the keyboard, the list reaches the keyboard, and the row is hit-testable).

### Added (owner request 2026-11-22: reload on the customer page; FR-M-063, ADR-M27)
- **Reload button and pull-to-refresh on the customer page.** Both ask the server for this customer now (`POST /customers/{id}/refresh`, already in the contract): ERP balance, invoices, installment lines and payments are stored like a pull, then a sync runs so queued work goes out. The top-bar button turns into a spinner while it runs. Messages (bn/en): "সার্ভার থেকে হালনাগাদ হয়েছে / Updated from the server"; offline "ইন্টারনেট লাগবে। ফোনে রাখা তথ্য দেখানো হচ্ছে। / Needs internet. Showing the data saved on this phone."; ERP busy (503/429); no longer yours (404, the phone's data is kept); no permission (403); otherwise the error code.
- Nothing unsynced is touched: the answer goes through the same `customer` pull handler as sync (pending field amounts and numbers typed on the phone are kept); the outbox is not changed.
- Fixed: on a narrow phone in English the "This month" card's title row overflowed when the invoice count line was long; the count now wraps.
- Fake API counts `customerRefreshCalls`. Tests: `test/flows/customer_detail_refresh_test.dart` (button, pull down, offline keeps data and outbox, English).

### Changed (owner report 2026-11-22: "App not installed" over an older build; ADR-M26)
- **A build on `main` without the release key now fails** (`apk` job, step "Decode keystore") instead of publishing a debug-signed APK. A debug key is generated anew on each CI run, so such APKs have a different signature every time and Android refuses them as an update. Other branches still build, with a warning.
- `tool/make_release_keystore.sh`: one-time helper to make the key and the four `STAFF_*` secret values (asks for the password; refuses to overwrite an existing key; output git-ignored: `*.jks`, `*.b64`).
- README "Release signing" explains the rule, the one-time uninstall for phones that have a differently signed build, and that the key must never change.

### Changed (owner request 2026-11-22: reinstall, attendance, break photo, default shift; FR-M-060, FR-M-061, ADR-M25, contract 1.36.0)
- **A reinstall no longer needs a new device approval.** The device id is now derived from Android's ANDROID_ID (UUID v5, name `bd.howlader.staff_app/device/<ANDROID_ID>`), read through the existing `com.howlader.staff/permissions` channel (`androidId`). The same phone gives the same id after uninstall and install. A phone that already has an id keeps it. Without a usable ANDROID_ID a random id is used as before.
- **Attendance survives a reinstall.** After each successful sync, if the phone has no attendance event today, it asks `GET /attendance/me/today` (1.36.0, once per day per app run) and stores the events under their own clientId as already sent (no outbox entry). Duty, breaks and tracking then show the real state; staff are not asked to work in again. The phone's own events always win.
- **No photo at breaks by default.** Without `attendance.selfieEvents` from the server the app asks for a photo only at work-in and work-out (server default since 1.36.0).
- **Which invoice is always in view** on the collect screen (FR-M-062): a labelled choice "কোন ইনভয়েসের টাকা / Which invoice" with the number of open invoices, or the single invoice shown read-only.
- **No shift data: 09:00–21:00** (was 09:00–18:00) in `DutySettings` and `MyShift` fallbacks.

### Changed (owner request 2026-11-22: deposit everything, then it goes to the ERP; FR-M-059, ADR-M24, contract 1.35.0, schema 14)
- **Every collection stays in your hand until you deposit, whatever the method.** Change and Delete on the cash-in-hand screen now also cover bKash, Nagad, Rocket, bank and other mobile collections (new section "মোবাইল / ব্যাংক আদায় (জমার সাথে যাবে)", from the phone's copy; online, as before, ADR-M23). The server no longer answers `NOT_CASH`.
- **One "সব জমা দিন / Deposit everything" action.** No amount to type: the deposit takes all the cash in hand (fixed) and every mobile/bank collection not handed in. Before saving, a confirm says: "এই ৳X নগদ ও ৳Y মোবাইল/ব্যাংক (মোট N টি আদায়) জমা দিলে অনলাইনে থাকলে সাথে সাথে ইআরপিতে পেমেন্ট হিসেবে চলে যাবে। জমার পর আর বদলানো বা মুছে ফেলা যাবে না।" (offline: as soon as the phone is online). If the money in hand changed between the confirm and the save, nothing is saved and the sheet asks again.
- **After the deposit nothing can be changed or deleted.** The collections lock on the phone the moment the deposit is saved (offline too; `collections.deposit_id`), and the server's `depositId` replaces it on pull. While a deposit is unsent, the cash-in-hand screen says so and offers no Change/Delete. A collection handed in reads "জমা হয়েছে / Deposited" on the timeline until the ERP posts it.
- **Deposit history:** `submitted` reads "জমা হয়েছে / Deposited" (final) with "N collections · mobile/bank ৳Y". "Waiting for verification" is gone (the saved message, the cash-in-hand line about earlier deposits). Older pending, verified, rejected and deleted deposits still show.
- **A deposit the server refuses** (`DEPOSIT_MUST_BE_ALL`, `DEPOSIT_EXCEEDS_ON_HAND`, `NOTHING_TO_DEPOSIT`, `SLIP_REQUIRED`, `STATUS_CHANGED`) stays in Problems with the reason in words and "the collections are back in your hand", with a "আবার জমা দিন" button instead of Retry. Its lock is taken off and cash on hand counts the money again. Nothing is deleted.
- **Local DB schema 14:** `collections.deposit_id`, `deposited_at`; `deposits.collection_count`, `non_cash_poisha`, `non_cash_count`, `failure_code`. Migration tested from every released schema.
- Fake API follows 1.35.0 (deposit-all rules and refusals, `submitted`, `depositId` on collections, PATCH and withdraw for any method, `officeVoid` for tests).
- Tests: `test/features/deposit_rules_test.dart`, `test/features/deposit_confirm_test.dart` (bn/en, online/offline), `test/flows/deposit_flow_test.dart` (edit/delete a mobile collection, deposit → locked, a pull keeps the lock, a refused deposit → Problems and unlocked, confirm vs save), `test/core/migration_test.dart`.
- Contract copy `docs/contract/openapi.yaml` updated to **1.35.0**. **Needs field-api 1.35.0**; an older server keeps verifying deposits and accepts part deposits.
- Known gap (unchanged): the deposit sheet still has no slip photo, so a bank deposit is refused with `SLIP_REQUIRED` (now explained in Problems).

### Fixed (owner report 2026-11-22: a co-work request could not be cancelled; FR-CW-002, contract 1.34.0)
- **The person who asked can cancel a co-work request.** Before, leaving took the requester out but the invitation stayed open for the others, so the request was never withdrawn. The server (1.34.0) now ends a session as soon as no accepted member is left. In the app the button reads "Cancel request" while nobody has accepted (the confirmation says it is withdrawn for everyone), and "Leave group" warns that the group ends when only two are in it. The office can end a co-work from the admin panel; the phone learns it on the next pull.
- Tests: `test/flows/cowork_flow_test.dart` (cancel before anyone accepts; leave with one partner). Contract copy 1.34.0.

### Fixed (owner report: error in the app after test builds; schema 13)
- **A phone that ran a test build from the middle of schema 12 stopped with "no such column".** Schema 12 grew while it was built (who made a promise, edited and voided collections), so such a phone had version 12 but some columns missing and the migration did not run again. Schema 13 runs one idempotent step that adds whatever is missing and nothing else. Test `test/core/migration_test.dart` (a middle-of-12 phone) plus every older version.

### Added (owner request 2026-11-22: cash in hand change/delete, other staff's work, PIN progress; FR-M-058, ADR-M23, contract 1.32.0)
- **Cash in hand: Change and Delete on every line not covered by a deposit.** Change: amount, payer, note. Delete: confirm naming the amount and customer, optional reason. The server refuses (and the app says why) when a deposit covers the cash, the ERP already took it, or it is being posted. Online only; the deleted line stays in the history as voided and its receipt number stays used. Test `test/features/cash_actions_test.dart`.
- A deposit the office deleted shows "deleted by office" in the deposit list; its money returns to cash in hand. The depositor gets the server's notification.
- **Other staff's work:** Today's Work has a "My work / Other staff" switch (day arrows work), and the notification screen has an "Other staff today" section, both from the phone's own copy with staff names. My own lists, performance, totals and cash stay mine only.
- A promise a colleague made on a customer assigned to me no longer counts as a promise I made today (Today's Work, end-of-day count).
- **PIN screen shows "Checking your PIN and signing you in…" with a spinner** while the PIN is checked, instead of an idle screen.
- Contract copy updated to 1.32.0, then 1.33.0.
- **A collection's timeline line says when it was edited ("edited · was ৳X", from `edited.previousAmountPoisha`; new column `collections.previous_amount_poisha`, schema 12) and a colleague's deleted collection says "deleted"** on the customer timeline and in the Other staff list. My own deleted line shows who voided it: "Deleted by you" (the collector withdrew it) or "Voided by office" with the office user's name and the reason (`voided.kind`, `byName`, `reason`; new columns `collections.voided_kind/voided_by_name/voided_reason` and `colleague_activities.voided_kind`, schema 12); a colleague's deleted line says the same.

### Added (owner request 2026-11-22: who did it; FR-M-057, ADR-M22, contract 1.31.0, schema 12)
- **Every visit, promise, collection and pin on a customer's timeline says who made it** ("visited by…", "promise taken by…", "by…", "pin set by…"), including colleagues' records of the same branch, which the phone now receives (field-api 1.31.0, ADR-046).
- Colleagues' records live in a new table `colleague_activities` (migration v11 → v12, tested), never in the user's own `visits`/`promises`/`collections`, so Today totals, cash in hand, reminders and targets are unchanged. A promise a colleague made on a customer assigned to me stays in my promises (I follow it up) and shows who made it (`promises.created_by_name`). A joint visit I took part in stays mine. The signed-in user's id is saved as `kv_settings.my_user_id` at sign-in.
- Pins: a colleague's pin proposal or applied pin appears on the timeline with the proposer's name; my own show the decision.
- Contract copy in `docs/contract/openapi.yaml` updated to 1.31.0. Tests: `test/features/colleague_activity_test.dart`, `test/core/migration_test.dart`.
- **Deploy order:** release this app before field-api 1.31.0 is switched on. An older app that pulls the widened feed would put colleagues' promises in its own list.

### Changed (owner request 2026-11-21: Today duty card is a summary, not buttons; FR-M-004)
- The duty card on Today no longer has Start work / Break / End work buttons (the Attendance tile has them). It is one collapsed line (on duty since…, on break, ended, not started) with the date. Tap it to open today's facts: office time set by the admin, attendance time and late minutes (or "on time"), break taken against the admin's limit and any minutes over, work-end time, and overtime. Tapping outside or the header closes it.
- After the office end time, while still on duty, an amber strip says "Office time is over. You can end work now." (tap opens Attendance). Overtime counts from the office end to the work-out time, or to now while still on duty (`DutySettings.overtimeMin`, test `test/core/duty_overtime_test.dart`).
- A live GPS icon sits left of the bell in the app header: green pin when location is on, red crossed pin when off (tap opens location settings). `core/location/gps_status.dart`.
- While on break, End work stays off and both the card and the Attendance screen say to end the break first.

### Fixed (owner report: battery "Allow" did not open the system dialog)
- Battery is no longer required to press Continue on the permissions screen, so a phone that cannot grant it is still usable. If the system dialog does not grant it, the app opens the system battery-optimisation list (falling back to battery saver, then app info) so the user can switch it off by hand.
- The fallback now walks a chain until one screen opens: system battery-optimisation list, battery saver, and the brand's own battery/autostart screen (Xiaomi/Redmi/Poco, Oppo/Realme, Vivo/iQOO, Huawei/Honor, Samsung, OnePlus, Tecno/Infinix/itel, Asus, Nokia), ending at app info. Xiaomi, Oppo, Vivo, Huawei and Transsion phones try their own screen first. Android below 6 has no battery optimisation and counts as allowed.
- Added the missing `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` permission to the Android manifest, so the system "let app run in background" dialog now opens. The native side now waits for the dialog result (`startActivityForResult`) instead of answering "denied" immediately, and falls back to the battery-optimisation settings page if the dialog cannot open.
Contract pinned: field-api `openapi.yaml` **1.27.0** (1.22.0 → 1.27.0, additive: 1.23.0 extra phone numbers, 1.24.0 this month on a customer and invoice counts, 1.25.0 duty hours per branch with break windows, overtime and late absences, 1.26.0 the collection board, 1.27.0 cash in hand by collection; `docs/contract/openapi.yaml`). The collection board needs the server at 1.26.0; on an older server its tab says it could not be loaded and the branch ranking still works. Adding phone numbers needs 1.23.0; break windows and the late-days setting need 1.25.0; everything else works with 1.22.0.

### Fixed (owner report: two GPS notifications while the app is open; FR-M-056, ADR-M21)
- The geolocator position stream no longer opens its own foreground notification while the native tracking service runs; the native service is started first and is the only "on duty" notification. If it fails to start, geolocator keeps one (tracking is never invisible). Test `test/core/tracking_settings_test.dart`.

### Added (owner request 2026-11-21: receipt as a PDF; FR-M-055)
- **PDF button next to "রসিদ শেয়ার"** on the success screen and the receipt screen: a one-page PDF, 80 mm wide, of the same receipt card; the share sheet prints, saves or sends it. Works offline. New package `pdf` (pure Dart). Test `test/features/receipt_pdf_test.dart`.

### Added (owner request 2026-11-21: installment detail like the ERP; FR-M-054, contract 1.14.0)
- **Every installment line says what the ERP knows**: "৯ অক্টো-এ পরিশোধ · ৪ দিন দেরিতে", or "কিস্তি বাদ পড়েছে" on a missed one (in red when late or missed). Tap a line to see the payments that went to it (date, receipt, amount).
- **Local DB schema 11**: `schedule_lines.paid_on`, `days_late`, `missed`, `payments_json`; migration tested from every released schema. Fake ERP sends the fields. Tests `test/flows/installment_detail_test.dart`.

### Added (owner request 2026-11-21: remove an added number from the app; FR-M-053, master FR-CUS-016)
- **A bin icon next to every number added in the field** on the customer page (once it reached the server; `customer.phone.manage`). A confirm names the number; the server is asked (`DELETE /customers/{id}/phones/{number}`, contract 1.23.0) and the number leaves the list. Online only, like the admin panel (ADR-M08 exception); offline the app says internet is needed. ERP numbers cannot be removed (no button; the server refuses too).
- Fake API answers the DELETE by the server's rules. Test in `test/flows/customer_phone_flow_test.dart`.

### Tests (plan item 3.1)
- Widget tests for the attendance hub screen (`test/flows/attendance_hub_screen_test.dart`): before work-in it shows "শুরু হয়নি" and the history section, with no layout errors.

### Build
- Every push to `main` builds the APK with build number = CI run number and publishes it as a **pre-release on the GitHub Releases page** (`staff-app-<version>-<build>.apk`), so each test build installs over the last one and can be downloaded without opening Actions.

### Added (owner request 2026-11-21: how many invoices my branches have; FR-M-052, master FR-CUS-018)
- **The customer list's count line now says how many invoices the customers in view have and how many still take money**: "৩৪ জন গ্রাহক · ইনভয়েস ৪১টি · বাকি আছে ২৯টি". It follows the branch picked in the top bar (one branch, or all my branches) and uses the customer page's rule (cancelled invoices not counted). From the phone's own invoices, offline; no schema or contract change. Unit test in `test/features/work_marks_test.dart`.

### Added (owner request 2026-11-21: overtime and break over the limit on the attendance history; FR-M-051, field-api FR-ATT-010/011, contract 1.25.0)
- **Every day of the attendance history now carries the server's marks in words**, next to the late mark: "ওভারটাইম ৪৫ মি" (green) and "বিরতি ১২ মি বেশি" (amber). On a weekly off day or holiday the worked time reads "ছুটির দিনে কাজ: ৩ ঘ ০ মি". Days with nothing to mark show nothing.
- **Local DB schema 10**: `attendance_day.overtime_min` and `over_break_min` (default 0; the next pull fills them). Migration from every released schema is tested (`test/core/migration_test.dart`); nothing unsynced is touched and no new snapshot is forced.
- Tests `test/flows/attendance_marks_test.dart` (pull handler, the marks on screen).

### Added (owner request 2026-11-21: the receipt of any collection, later too; FR-M-050)
- **A receipt screen for every collection on the phone** (`/receipt/:clientId`): the same receipt the customer saw, with "রসিদ শেয়ার" (the phone's share sheet sends it, saves it or prints it) and "গ্রাহক খুলুন". Works offline.
- Opened by a tap on a collection in **Today's Work** (any day) and by the new "রসিদ" button on a collection in the **customer's timeline**. Until now the receipt was shown once, right after collecting.
- The receipt is shared as an image, as before. A PDF file needs two new packages and is left for when the build tools are available here.

### Added (owner request 2026-11-21: where my cash on hand came from; FR-M-049, field-api FR-CASH-007, contract 1.27.0)
- **"কোন আদায়ের টাকা হাতে আছে"** on the cash card (Me): a list of the cash collections not yet covered by a deposit, newest first, each with the customer, the invoice, the receipt number, the time and the amount still in hand ("মোট …-এর বাকি" when a deposit covered part of it). A tap opens the customer. The total and deposits waiting for verification are on top.
- A deposit pays off the oldest collections first (the server's rule, said under the list). Online; when this phone still holds unsent money the screen says that it is not in the list.
- Tests `test/flows/cash_in_hand_test.dart`; demo data in the fake API.

### Added (owner request 2026-11-21: one board for everyone, verified money, month and all time, a crown; FR-M-048, field-api FR-REP-007)
- **"আদায় বোর্ড" is the first tab of the leaderboard**: everyone who collected, in every branch, ranked by the collections the ERP has accepted. "এই মাস" and "সর্বকালের" switch the period. Money still waiting for the ERP is not counted (said under the list).
- **First place wears a crown** (people who are level share it). A manager or an admin who collects is on the board with their role named, ranked by collections alone.
- My place and my verified amount are on top; my row is highlighted; people with nothing verified yet are listed below without a rank.
- The earlier board (my branch, today / this month, four measures) is the second tab, "শাখার র‍্যাঙ্ক", unchanged.
- Shown when the office turns on "Field staff can see the leaderboard" for the branch, as before. The office can narrow the board to the own branch (`reports.leaderboardScope`).
- Online only. Tests in `test/flows/targets_reports_test.dart`; demo data in the fake API.

### Fixed (2026-11-21: the phone follows the office's duty settings; FR-M-047, field-api contract 1.25.0)
- **The app read setting names the server never sends** (`dutyStart`, `dutyEnd`, `lateGraceMin`, `maxBreakMin`, `geofenceRadiusM`, `cashBlockOverLimit`), so with the live server it always used 09:00–18:00, 15 minutes grace, 60 minutes break, 150 m and "warn only", whatever the office had set. It now reads the server's own keys: `attendance.defaultShift` (per branch), `collections.geofenceM`, `cash.limitMode`, `attendance.lateDaysPerAbsent`. The old names are kept as a fallback.
- **Friday break window**: break time inside the branch's window of the day (e.g. Friday 12:30–15:30) is not counted against the break limit; the "break too long" warning uses the same rule as the server.
- **Late days per absent day** on the attendance hub and Performance follow the server setting (2 until it says otherwise; 0 hides the count).
- The "far from the customer" question (FR-M-043) now uses the same distance as the office's `far_from_pin` flag.
- Rules in `core/settings/duty_settings.dart`; unit tests `test/core/duty_settings_test.dart`. A staff member with a named shift of their own still sees the branch hours on the duty card (the calendar screen shows their own shift).

### Added (owner request 2026-11-21: who paid this month; FR-M-046)
- Two new chips on the customer list with their counts: **"এ মাসে দিয়েছে"** (an ERP payment dated this month, or field money still waiting for the ERP) and **"এ মাসে দেয়নি"** (owes money and gave nothing this month). Same rule as the money work mark; sorted by days overdue, so long-overdue customers come first in both. They follow the branch picked in the top bar and combine with search.
- From the phone's own data, works offline. No schema or contract change.

### Fixed (owner request 2026-11-21: the branch switch filters everywhere; FR-M-045)
- Picking a branch in the top bar narrowed only the customer list. Today's priorities and counts, the map, the collect customer picker and the numbers on the list's filter chips still showed every branch. All of them now read one provider (`branchCustomersProvider`, rule `inBranch`), so the switch changes them together; "সব শাখা" shows everyone.
- A picked branch that is no longer on the phone falls back to all branches instead of breaking the dropdown.

### Added (owner request 2026-11-21: the bell shows what waits for me; FR-M-044)
- **Notifications screen behind the bell** (`/alerts`): promises due today (customer name + amount), new tasks, co-work requests, unread notices from the office and handovers waiting for an answer. A tap opens the customer or the page that deals with it. Built from the phone's own data, so it works offline; the bell's number is the count of these items.
- **The coloured top bar is now on every main tab for everyone**; with one branch it shows the branch name instead of a dropdown. The dropdown's first entry reads "সব শাখা / All branches". The bell used to open Me and count sync problems; those stay on the Me tab's badge.
- Fixed: the four work marks ran 6 px over the edge on Today's narrow customer rows; they now scale down to fit.
- New extension point `alertSources` on `FeatureManifest` (promises, tasks, cowork, notices, handovers register one each); `alertsProvider` joins them. No schema or contract change.
- These are in-app notifications. Notifications on the phone while the app is closed need the Firebase project (owner decision D-1).

### Added (owner request 2026-11-21: confirm work done far from the customer; FR-M-043)
- **Collecting or recording a visit far from the customer's pin asks first**: "আপনি গ্রাহকের পিন থেকে X দূরে আছেন। তবুও রেকর্ড করা যাবে; অফিস দূরত্বটি দেখতে পাবে।" with "ফিরে যান" and "তবুও রেকর্ড করুন". It never blocks (money taken at the shop or on the road must still be recorded). The visit screen already showed a warning line; the collect flow had nothing.
- "Far" = outside the server's `geofenceRadiusM` (150 m until the server says). No fix or no pin: no question. The distance goes to the server with the record as before; field-api flags collections `far_from_pin`.
- Rule in `core/location/geofence.dart`, dialog in `core/ui/far_confirm.dart`; unit tests `test/core/geofence_test.dart`.

### Added (owner request 2026-11-21: attendance reminder on Home, late warning and history on Performance; FR-M-042)
- **Attendance tile on Home** shows whether today's attendance has been given: an amber "!" and "হাজিরা বাকি" until the work-in, a green tick and "হাজিরা হয়েছে" after it (colour, icon and words).
- **Performance**: when the month has late days, a warning says "এ মাসে দেরি N দিন · অনুপস্থিতি ধরা হবে M দিন" (two late days = one absent day, FR-M-040), and a button "দিন অনুযায়ী কাজের ইতিহাস" opens Today's Work for that month (today, or the last day of an earlier month; the arrows go through the days).
- Tests: `lastDayOfMonth` in `test/core/clock_test.dart`.

### Changed (owner request 2026-11-21: everything I did today, and on earlier days; FR-M-041)
- **Today's Work lists all of the day's work**, latest first: visits, collections, promises, notes, map pins sent, calls and tasks reported done. Before it had visits and collections only. A row opens the customer (or the task).
- **Earlier days**: the arrows in the top bar go back a day at a time (and forward again up to today); `/today-work?date=YYYY-MM-DD` opens a given day.
- **Counts at the top**: visits, money posted in the ERP, money pending in ERP as its own chip (never one sum), promises.
- **Customer names** are shown for every row (a visit without a collection used to show the customer's id).
- New extension point `workLogSources` (`core/feature/feature_manifest.dart`): each feature lists the user's own work of a business day from its own table; the screen only merges. The `today` feature no longer imports the visits feature's internals or reads its table.
- A map pin proposal has no time column; the moment comes from its UUIDv7 client id (`uuidV7Time`).
- Tests: `test/features/work_log_test.dart` (counts, order, day bounds, UUIDv7 time). Device check pending.

### Fixed (owner rule 2026-11-21: two late days = one absent day; FR-M-040)
- The attendance hub marked a late day red only when the day before or after was late too. The owner's rule is by count, not by neighbours: **every two late days in a month are one absent day**. The 2nd, 4th, … late day of a month is now the one marked "অনুপস্থিতি হিসেবে গণ্য"; other late days stay amber.
- A line above the history says "এ মাসে দেরি N দিন · অনুপস্থিতি ধরা হবে M দিন" (amber, red once an absent day is counted).
- Rule in `attendance_domain.dart` (`lateTally`), unit tests in `test/features/late_tally_test.dart`. The pair size is 2 on the phone until the server sends it as a setting (open decision OD-M07).

### Changed (owner request 2026-11-21: hours and minutes, years / months / days; FR-M-039)
- A count of days is shown as its two largest units (`Fmt.daySpan`): the overdue badge says "১ বছর ৭ মাস বকেয়া" for 584 days, "১ মাস ১৫ দিন বকেয়া" for 45, "২০ দিন বকেয়া" for 20 (a month is 30 days, a year 365; never used to work out a date).
- Minutes are shown as hours and minutes (`Fmt.minutes`): late time on Me and in the attendance hub ("১ ঘ ২০ মি দেরি"), the visit suggestion, and the shift's late grace and break limit.
- Tests: `test/core/spans_test.dart`.

### Added (owner request 2026-11-21: who has been dealt with this month; FR-M-038, master FR-CUS-017)
- **Four work marks on every customer row, in every filter**: visited (today / this month), money (in the ERP this month / collected and still waiting for the ERP), open promise, and map pin set or missing. On = status colour and icon, off = grey outline; each has its meaning in words for TalkBack. They replace the two small dots on the avatar (which only said "visited today" and "promise today").
- **"এ মাসে" card on the customer page**: visited today or the last visit date, money in the ERP this month, money still pending in ERP on its own line (never one sum), the open promise, and "ইনভয়েস Nটি · বাকি আছে Mটি".
- Worked out on the phone from what it already holds (last visit, ERP payments, pending field money, open promise, pin, invoices), so a mark is right the moment a visit or a collection is saved, also offline. Dates are Dhaka dates (the old dot used the phone's own time zone).
- No database change. Contract file updated to 1.24.0 (the server's `activity` is not needed by the app).
- Tests: `test/features/work_marks_test.dart` (mark rules, Dhaka month boundary, ERP money per customer).

### Added (owner request 2026-11-21: several phone numbers for a customer; FR-M-037, master FR-CUS-016)
- **"নম্বর যোগ করুন" on the customer page** (permission `customer.phone.manage`): a sheet with one row per number (number + whose number) and "আরেকটি নম্বর", up to five added numbers per customer. Bangla digits, spaces, dashes and `+880` are accepted; a wrong number, one the customer already has, or one typed twice is named under its field.
- **Works offline**: the numbers show on the customer at once with a cloud icon, and go to the server as one `customer_phone` mutation (id made once, kept on every retry). A pull never removes a number that is still waiting. A refused mutation takes its numbers off the list again and stays visible in Problems.
- **Marks**: every ERP number says "ইআরপি" (the main one in the primary colour), every added one "যোগকৃত" with whose number it is. Before, the second and later numbers were all shown as "added", also when they came from the ERP.
- Added numbers are kept by field-api only; nothing is written to the ERP. Calls are still logged by the number's index, and ERP numbers keep their places at the front.
- No database change: `customers.phones_json` keeps ERP numbers as plain strings and stores an added one as `{n, s, l, p}`; older rows read unchanged.
- Tests: `test/features/customer_phones_test.dart` (stored list, server shapes, pending kept across a pull, typing rules), `test/flows/customer_phone_flow_test.dart` (offline add → push → pull; nothing queued for numbers already there).

### Fixed (owner report 2026-11-21: a partly paid installment looked unpaid and the overdue under the list was wrong; FR-M-036)
- **Installment lines on the customer page.** The row added the late fee to the line amount a second time (`amountPoisha` already includes it, contract `Plan.schedule[]`), so "left" was too high on lines with a late fee, and a partly paid line past its date lost its **Overdue** state (it was relabelled "partly paid" in the due-today colour). Now: left = amount − paid; a line past its date stays Overdue and shows "পরিশোধ X · বাকি Y" under the date; a line with nothing left is Paid.
- **"N of M paid"** counts only lines with nothing left (a stale stored status no longer counts).
- **Each invoice says what is open:** "Nটি বাকি · বকেয়া X" under the progress bar: installments with money left and the unpaid part of the lines past their date. The header total already came from the server and was right; the list now agrees with it.
- Rules are pure functions in `customers/src/domain/schedule.dart` with unit tests (`test/features/schedule_line_test.dart`). No schema, contract or string change.

### Fixed (2026-11-21: `main` did not pass CI)
- `flutter analyze` failed on two unused imports in `attendance_widgets.dart`, so the tests and the APK build were skipped. Removed.
- Golden diff images of a failed local screenshot run (`test/screenshots/failures/`) were committed; removed and git-ignored.

## [0.12.5] — 2026-11-20
Contract pinned: field-api `openapi.yaml` **1.22.0** (unchanged). No server change needed.

### Added (owner request 2026-11-20)
- **Attendance hub screen** (`/attendance`): middle screen before work-in showing today's duty status (color-coded header), in/out times, work duration, break total, late warning, GPS-off banner, Break / End Break / End Work action buttons, and a full 60-day attendance history list from the server snapshot.
- **3 quick-action tiles on Today**: Attendance (→ hub), Today's Work (→ `/today-work`), Performance (→ `/performance`), shown when the user has access.
- **Today's Work screen** (`/today-work`): chronological log of today's visits (with outcome icon) and collections (receipt + amount), merged and sorted by time, with visit count + collected total chips at the top.
- **Colored branch top bar** in the shell: `primaryContainer` background, store icon, 2/3-width branch dropdown ("All" for all-branches), notification bell with badge count on the right (navigates to Me tab).
- **Customer list visit/promise dots**: small colored dot overlay on the customer avatar — green when visited today (`lastVisitAt` date = today), primary-blue when the customer has an open promise today.
- **Consecutive-late absence indicator**: in the attendance hub history list, any day that is part of a 2+ consecutive late streak is highlighted red with an "অনুপস্থিতি হিসেবে গণ্য" label; a single late day stays amber.
- **Invoice summary row on customer detail**: 3-column Total / Paid / Outstanding row under each plan header.
- **Partial installment display**: installments that are partially paid now show "Paid X · left Y" regardless of server status (overdue partial lines are correctly identified on the client).
- **Multiple phones on customer detail**: all phone numbers shown with ERP-primary chip; each taps to call.

### Admin-web (2026-11-20)
- **Sidebar reorganized into 4 groups**: Field Work (customers, map, collections, visits, tasks…), People (staff, attendance, leave, targets, areas), Insights (live map, routes, reports, leaderboard, data-quality), Admin (unchanged).

## [0.12.4] — 2026-11-19
Contract pinned: field-api `openapi.yaml` **1.22.0** (unchanged). No server change needed.

### Fixed (owner report 2026-11-19: staff saw only their assigned customers; a customer vanished after a pin; no distance on Home)
- **The whole branch now reaches the phone** (FR-M-032). Root cause, checked against the live server with a real staff login: `GET /sync/bootstrap` answers `items` + a snapshot `nextCursor` + `pullCursor` (contract `SyncBootstrapResponse` since 1.5.0), but the app read it like a pull page (`changes`), so it stored **none** of the snapshot. A phone only got customers that changed later on the change feed (an assignment, a pin), which looked like "only assigned customers". The server was sending all of them (32 of the test branch, 28 unassigned). The fake API answered bootstrap like a pull, which is why tests never caught it; it now uses the real shape, pages the snapshot, and refuses a snapshot cursor on /sync/pull like the server.
- **One fresh snapshot after the update:** a phone without the new mark (`kv sync.snapshotFormat`) takes the snapshot again on its next sync. Bootstrap only upserts: the outbox, collections and anything unsynced are untouched. No schema change.
- **Distance on Home and the customer list** (FR-M-005): the phone's position was read once from Android's last known position, which is often empty, so no distance showed. While on duty the app now takes a fresh foreground fix and refreshes it every 2 minutes (only shown on the phone, never stored or sent; off duty it uses the last known position only).

### Added
- **Same-day repeat visit warning** (FR-M-035): the visit screen says when the customer was already visited today (how many times, last check-in time). Saving is still allowed (the customer may not have been home earlier).
- Tests `test/features/sync_bootstrap_test.dart`: the bootstrap shape, a paged first login, an older phone taking one fresh snapshot with its outbox kept, the same-day visit rule across Dhaka midnight.

## [0.12.3] — 2026-11-19
Contract pinned: field-api `openapi.yaml` **1.22.0** (unchanged from 0.12.2). Works best with field-api PR #23, which sends a whole branch in small, fast pages.

### Fixed (owner report 2026-11-19: the customer list was blank after login, with no way to load it)
- **Customer list: pull down or tap the reload button** (top bar) to load now (FR-M-032). It runs the same sync as "Sync now".
- **No more blank screen:** when no customer is on the phone the list says whether the first load is running (with progress), failed (with the error code) or has not happened, with a Reload button. "No customers match" stays for an empty filter.
- The customer count row no longer overflows at large font sizes.
- **"Still loading" banner:** while customers are downloading, a banner above the rows says "গ্রাহক লোড হচ্ছে… (N জন)" with a spinner and progress bar, so a half-filled list is not mistaken for the whole branch.
- **Customers tab loads by itself:** opening it with no customer on the phone starts a sync at once (the first load after login already runs in the background; the app still opens on Today).

### Added (owner request 2026-11-19)
- **Online / offline line on every screen**, just above the tabs: green dot + "অনলাইন" while the server answers, grey dot + "অফলাইন" when the phone has no network or the last sync could not reach the server (`OnlineStrip`, core/ui/chips.dart). Losing the network turns it grey at once; getting it back starts a sync, and the dot turns green when the server answers.
- Tests `test/flows/customer_list_reload_test.dart`: empty phone shows Reload, offline reload shows the failure, a reload that gets a fresh snapshot fills the list; opening the tab empty loads by itself; the online/offline line on every tab.

## [0.12.2] — 2026-11-19
Contract pinned: field-api `openapi.yaml` **1.22.0** (field-api PR #22, ADR-041; `docs/contract/openapi.yaml`).

### Fixed (owner report 2026-11-19: work-in saved, but the live map stayed empty)
- **Indoor fixes are no longer thrown away** (ADR-M20). The phone dropped every point worse than `maxAccuracyM` (50 m); indoors it reports 100–500 m, so nothing was ever sent. Points up to 5 km are now sent; the server keeps the rough ones for the live map only. A rough fix never becomes the reference for the speed check or the visit suggestion. The speed check allows for both fixes' accuracy (GPS error is not movement).
- **A position every few minutes even when standing still:** with no point from the stream for 2 minutes (a distance filter sends nothing while still), the tracker takes a one-off fix. Tracking also takes one right at the work-in and uploads the first point at once.
- Heartbeat every 5 minutes (was 15), so the office sees sooner that the phone is alive.
- **Times show in Bangladesh time with AM/PM** (owner request): `formatTimeDhaka` is 12-hour, e.g. `৯:০৮ AM`, the same as admin-web.

### Added
- Tests: rough fix kept, noise beyond 5 km dropped, jitter within accuracy not "impossible speed"; a quiet stream still sends a point at work-in and again after 3 minutes, rough fixes included.

## [0.12.1] — 2026-11-19
Contract pinned: field-api `openapi.yaml` **1.21.0** (field-api PR #20, ADR-040; `docs/contract/openapi.yaml`).

### Fixed (owner report 2026-11-19: attendance always "1 waiting", so no location reaches the live map)
- **Attendance never waits for its photo** (ADR-M19). Since 0.4.0 the app held each attendance event until its photo was uploaded. When the upload failed (server not redeployed, wrong `PUBLIC_BASE_URL`, weak network) the work-in never reached the server, the server treated the staff member as off duty and refused every location point. Now the event is sent at once, like a visit; the photo uploads on its own and is linked afterwards with the new `attendance_selfie` mutation (after its event, via `dependsOn`, once per event). The server flags an event without a photo `no_selfie` until the photo is linked.
- **Phones already stuck recover by themselves:** at start-up the app sends any attendance event an older version held for its photo (`releaseHeldAttendance`). Nothing is deleted; the photo is linked when it uploads.
- The camera is still required where the office asks for a photo; only the upload no longer blocks anything.

### Added
- `attendance_selfie` in the known mutation types; `OutboxWriter.release` returns whether a held row was released.
- Test hook `FakeFieldApi.uploadsFail`. Tests in `test/flows/attendance_selfie_flow_test.dart`: events go at once while uploads fail, location is not blocked, photos linked later exactly once each; a held work-in from an older app is sent at start-up and then gets its photo.

## [0.12.0] — 2026-11-19
Contract pinned: field-api `openapi.yaml` **1.20.0** (field-api PR #17, ADR-037; `docs/contract/openapi.yaml`).

### Added (owner request 2026-11-18: the office gives a staff member a free-form task with a note; FR-M-033)
- **Tasks from the office** (new feature `tasks`, flag `module.tasks`, permission `task.work`; master FR-TASK-001..005): a job with a title, a note and an optional due date, not tied to a customer. It arrives as the `task` sync entity (the snapshot holds open tasks and the ones closed in the last 30 days), shows on **Today** (overdue first, then "new", then "to do") and as **Me → আমার কাজ** with the number still to do, and opens in a list (to do · waiting for the office · finished) and a detail page with the office's note, history and, when it was sent back, the reason.
- **"কাজ হয়েছে"** (the work is done): an optional note, saved on the phone at once and sent as the `task_resolve_request` mutation, so it works without a network. The task then reads "will be sent" until the server has it and "office is checking" after. Only the office makes it resolved; if the office sends it back, the reason shows and the button returns. A task the office cancelled while the tap was waiting just shows as cancelled.
- Opening a task clears its "new" marker (local only).
- The phone shows a new task on the next sync. A lock-screen push needs FCM, which is not built yet; the server already creates the `task.assigned` notification for it.
- **Close-the-app question** (FR-M-034): pressing back at the root of the signed-in app (any of the four tabs) asks "অ্যাপ বন্ধ করবেন?" with "থাকুন" (focused) and "অ্যাপ বন্ধ করুন"; the second back while it is open only closes the question. Screens opened above the tabs go back one step as before.
- DB schema **9**: new table `tasks` (nothing else touched; no new snapshot is forced). `task_resolve_request` added to the known mutation types.
- Tests: `test/flows/tasks_flow_test.dart` (arrival, "new", offline "done" as one mutation then confirmed, sent back, cancelled while waiting, never dropped while queued, ordering and Dhaka overdue), `test/flows/tasks_screens_test.dart` (Today → Me → list → detail → "done" with a note offline → sent back; back at the root), `test/app/exit_confirm_test.dart`, `test/core/migration_test.dart` (schema 8 → 9, `_dropV9`).
- The fake API (demo and tests) knows tasks: `addTask`, `decideTask`, the `task_resolve_request` mutation with the real rejection codes, permission `task.work` and flag `module.tasks`.

## [0.11.0] — 2026-11-19
Contract pinned: field-api `openapi.yaml` **1.19.0** (field-api PR #18, ADR-038; `docs/contract/openapi.yaml`).

### Added (owner request 2026-11-18: staff see every customer of their branch, staff in several branches; FR-M-032)
- The phone now holds **every customer of the staff member's branches**, assigned or not (server setting `customers.staffVisibility`, default whole branch). Staff can open, visit, call and collect from any of them.
- **Several branches:** when the phone holds customers of more than one branch, every customer row says which branch it is in, and the customer page shows the branch.
- Customer page: for someone else's or an unassigned customer, a line says whose customer it is ("রাকিবের গ্রাহক" / "কাউকে বরাদ্দ নেই").
- Customer list: the **আমার (Mine)** filter chip appears once colleagues' customers are on the phone.

### Changed
- **Today** lists the user's own customers and the ones nobody is assigned to, never a colleague's (before, everything on the phone was the user's own). The collect picker suggests the same first; search still finds everyone.
- DB schema **8**: `customers.branch_id`, `branch_code`, `branch_name_bn`, `branch_name_en`, `assignee_name`. The v8 step resets `bootstrap_done`, so the first sync after the update takes a fresh snapshot of the whole branch (it only upserts: outbox, collections and everything unsynced stay). Migration test from every released schema.
- A reassigned customer is no longer removed from the old assignee's phone while it is still in their branch (field-api now sends an upsert).

## [0.10.2] — 2026-11-18

### Fixed
- **Live location lost while the work-in was still unsent** (owner report 2026-11-18: staff online and on duty, but nobody on the admin live map; attendance stuck on "sync pending"). The server keeps location points only while it knows the person is on duty (FR-LOC-001), and it learns that from the work-in. The app sent points even when the work-in was still waiting for its photo, so every point was refused as `OFF_DUTY` and then deleted from the phone. Points now wait in the phone's queue while an `attendance_event` is held, pending or sending (`LocationTracker.uploadPending`), and go out as soon as it reaches the server (`locationBackgroundProvider` watches `OutboxReader.watchUnsentOf`). The queue cap still applies. The photo itself could not upload because the test server had no file storage; that is fixed on the server side (field-api contract 1.18.0, ADR-039): no app change is needed for it, the app retries the stuck photos on its own.
- Test `points wait on the phone until the work-in is on the server, then go out` in `test/flows/location_flow_test.dart`.

## [Unreleased]

### Changed
- Shared design tokens v1.1 (docs only, mirrors admin-web `docs/03-design-guide.md §2.3a`, admin ADR-W18): pay-state colours (`payState.bad`, `missedMany`, `missedOne`, `dueToday`, `onTrack`, `paidOff`, each pin / fg / bg, light and dark) and the pin shadow, from field-api contract 1.14.0 `PayState` (ADR-035). `docs/design-tokens.json` is the same file as admin-web's again. Nothing in the app changes yet; its map keeps the `status.*` markers.

### Fixed
- Widget-flow tests now set Bangla explicitly for Bangla assertions and mock the enabled GPS service/permission checks, so they remain deterministic with the app's English default and do not call a platform channel.

## [0.10.1] — 2026-11-18

### Added
- Build against the live test server without typing flags (owner request 2026-11-18, ADR-M16): `config/live.env` is committed with public values only (`APP_ENV=staging`, `API_BASE_URL=https://howlader-apps-api.vercel.app/api/v1`, `API_MODE=live`). No token, key or password is in it or anywhere in the app; the app talks only to field-api, never to the ERP.
- Android Studio run configurations in `.run/`: **Live API** (debug), **Live API (release)** and **Demo (no server)**. They appear in the run list after `git pull`.
- `make apk-live` and the README command `flutter build apk --release --dart-define-from-file=config/live.env`; CI uploads a live APK (`staff-app-live-apk`) beside the demo APK.
- Guard test `test/core/live_config_test.dart`: committed `config/*.env` files may hold only `APP_ENV`, `API_BASE_URL` and `API_MODE`, nothing that looks like a secret, an `https` field-api URL ending in `/api/v1` and never the ERP; every `.run` configuration uses a file that exists; Android does not allow cleartext HTTP.

### Changed
- `Env.fromValues` holds the define rules (used by `Env.fromDefines` and the guard test); behaviour is unchanged and a build without defines is still the demo.
- Test fix: the call-record flow test checked that the pushed JSON has no `017` anywhere, which failed whenever the random UUIDv7 `clientId` happened to contain those digits (CI run on PR #10). It now checks that none of the customer's real numbers (last 8 digits) and no phone field are in the payload, which is stricter and not random.
- README: how to run against the live server, and the two admin steps before the first login (staff user with linked ERP employee; minimum app version `0.10.0` while the app is below 1.0.0, because the server default `1.0.0` shows "update required").

## [0.10.0] — 2026-11-18

### Added
- Contract pinned to field-api 1.13.0, the shape of the real Laravel ERP (field-api ADR-033, master FR-ERP-006; field-api PR #10, merge c69ed55). The ERP itself was not changed.
- ERP invoice details on the customer page (FR-M-030): each plan is one ERP invoice and shows its invoice number (`INV-…`), "credit sale" or the installment count, how often installments fall due (monthly, weekly, daily, every N days), "pay by" for a credit sale, any written-off amount, the products with model, quantity and serial numbers, and the plan's own guarantor. A line whose late fee the ERP added shows "incl. late fee". Lines the ERP rolled forward (amount 0) are hidden, with a note saying how many. Returned and cancelled invoices are listed last, muted, with "not collectable".
- Customer header: the ERP's detailed address (when it differs from the address), the ERP "directions" text with a signpost icon, and the ERP risk grade (colour + icon + label; medium and high risk also say so in words).
- Customer timeline: the ERP method name, the collector's name, "advance" and "removed in the ERP" on ERP payments.
- Same-day warning in the collect flow (FR-M-031, open decision OD-27): the ERP takes one payment per installment invoice per day, so when the chosen invoice already has a payment today (an ERP payment on the phone, or a collection recorded on this phone today) the amount and review steps say the office may need to decide on it. The collection is still saved and sent; the server turns it into a conflict instead of dropping it. Credit invoices are not warned about.
- Database schema 7: `customers.detailed_address`, `directions`, `erp_risk_json`; `plans.kind` (default `installment`), `invoice_no`, `sale_date`, `frequency`, `custom_days`, `items_json`, `guarantor_json`, `written_off_poisha`; `schedule_lines.late_fee_poisha`, `rolled`; `erp_payments.method_label`, `collector_name`, `advance`, `discount_poisha`. Migration tests from schema 1 to 6.
- Demo API: invoice numbers, products with model and serial, monthly frequency, ERP receipt numbers (`PAY-YYYYMMDD-NNNNN`), method names and collectors, a late fee on some overdue lines, risk grades, detailed addresses and directions.

### Changed
- The collect flow offers only invoices that can still take money (not returned, cancelled or settled), and names them "invoice number · product".
- ERP payments are linked to their invoice by `erpPlanId` (the 1.13.0 name); `planId` is still read.
- Tests: ERP shape unit tests (same-day rule, collectable invoices, products, risk, guarantor phones, customer pull with rolled lines, late fees and today's paid invoices), migration test from schema 6; screenshots 29-customer-erp, 30-customer-invoice, 31-collect-same-day; 04, 10 and 13 updated.

## [0.9.0] — 2026-11-17

### Added
- Contract pinned to field-api 1.12.0 (leave cancel and filters, holiday ids, my shift, broadcast `ackedAt` and recipients, `broadcast_ack` mutation, contact attempt `target`; field-api PR #9, merge 8a57b85).
- Notices from the office (FR-M-027, master FR-NOT-005, owner request 2026-11-17), flag `module.notifications`: notices arrive with every pull (entity `broadcast`) and are kept on the phone. `/notices` lists them newest first with a read state chip (colour + icon + label: must read, unread, read); `/notices/:id` shows the whole notice in the user's language and a "পড়েছি" (I have read it) button. The tap is saved at once and sent as the `broadcast_ack` mutation with the tap time, so it works offline; until the server confirms it the screen says "read, will be sent". A pull that has not seen the tap yet keeps it. Today shows a banner while a must-read notice is not read; the Me tab shows the unread count.
- Leave, holidays and my shift (FR-M-028, master FR-ATT-008 / FR-SET-002 / FR-SET-003), on the attendance flag: Me → "Leave" lists my requests with status (pending, approved, rejected with the manager's reason, withdrawn) and lets me withdraw a pending one; "Ask for leave" (casual, sick, other; from, to, reason) checks the dates before sending (end before start, more than 31 days, overlap with a pending or approved request) and shows the server's answers (overlap, too long, already decided). "Work calendar" shows this year's holidays for my branch (national or branch only) and my shift (hours, weekly off, late grace). Asking and withdrawing need the network (ADR-M08 exception, see decisions); the last answers are kept and shown offline with their time.
- Guarantor (FR-M-029): the customer page shows the guarantor's name and phone from the ERP data on the phone, with a one-tap call. After the call the same outcome sheet as customer calls appears and the attempt is logged offline as a `contact_attempt` with `target: guarantor` (no phone index; the number is never stored or sent). The customer timeline says "Called the guarantor".
- Database schema 6: table `broadcasts`; `contact_attempts.target` (default `customer`, so older calls stay customer calls). Migration tests from schema 1, 2, 3, 4 and 5.
- Demo API: two notices (one must-read), an approved leave, the 1.12.0 leave rules (overlap, 31 days, cancel only while pending), branch and national holidays, my shift, and the `broadcast_ack` mutation.

### Changed
- Tests: notices, leave and guarantor flow tests (offline read sent later with the tap time, Today banner until read, new notice on the next sync, ask / overlap / withdraw / decided, offline cache with time, form rules, holidays and shift cached, guarantor parsing, guarantor call payload without the number).

## [0.8.0] — 2026-11-17

### Added
- Contract pinned to field-api 1.11.0 (map pins, `customers.staffPinApproval`; field-api PR #8, merge d5a0123).
- Map pin screen (FR-CUS-011, owner request 2026-11-17), replacing the GPS-only pin screen at `/customers/:id/pin`: the pin stays in the middle and the map moves under it, as ride apps pick a pick-up spot (drag, pinch, tap a spot to bring it under the pin; no rotation). It starts at the customer's pin (drawn hollow for comparison), else at the phone's position; the my-location button brings the map back to the phone. It shows the coordinates, how far the pin moved, and how far the phone is from the pin (warning above 300 m). Coordinates can be typed or pasted (decimal, N/E degrees, map links with `@lat,lng` or `q=lat,lng`, Bangla digits; longitude-first pairs are swapped). A camera photo of the house is optional; a note too. Works offline: the pin is saved and sent later.
- What happens is said before sending: under `customers.staffPinApproval = when_missing` (default, owner decision 2026-11-17) a pin for a customer without a usable location is set as soon as it is sent ("Set pin"); moving an existing pin, a phone reporting a fake location, or the `always` setting waits for a manager ("Send for approval"). Outside Bangladesh cannot be sent. The customer's status line says "set as soon as it is sent" while the pin waits in the queue.
- The proposal goes as `method: map` with `deviceGeo` (the phone's fix, or null), so the manager sees how far away the staff was; the server's `approved` push result clears the status line at once and the pin arrives with the same sync.
- Database schema 5: `location_proposals.method` (`gps` for rows from before 0.8.0, which keep their old body) and `location_proposals.device_geo_json`. Migration tests from schema 1, 2, 3 and 4.
- Demo API: the 1.11.0 pin rules (auto-apply for pinless customers, approved pins update the customer) and the setting.

### Changed
- A pin no longer needs the phone at the door with ≤ 30 m GPS accuracy, and the photo is optional (owner request: pin like in Uber). The manager still sees the phone's distance and any fake location.
- Tests: map pin rules and coordinate parsing (unit), map pin flows (photo and no photo, offline, auto-apply, moved pin and fake location wait, approval brings the pin, old GPS rows), a widget test of the screen (drag, typed coordinates, set pin), screenshot 14 updated.

## [0.7.0] — 2026-11-17

### Added
- Contract pinned to field-api 1.10.0 (targets and reports).
- My daily target on Today (FR-COL-015, owner request 2026-11-17): `/sync/pull` carries `target` (MyTarget: amount, visits, personal or branch, working day) while flag `module.targets` is on; it is stored on the phone, so the Today card works offline. The card compares today's field collections with the amount target and today's visit credit (single + co-work × `cowork.visitCredit`, worked out on the phone) with the visit target, shows "My target" for a personal target, a "Target met" pill, and "Day off, no target today" on a weekly off, holiday or approved leave. A target from another day is ignored.
- My performance (`/performance`, FR-M-021 / FR-REP-005, flag `module.reports`, self-service): month switcher (this month and 11 back); collected this month against the target to date and the whole month, with posted vs pending in ERP; visit credit against the target to date, single and co-work visits; promises kept, days present, late days; my place in the branch when the leaderboard is visible; a daily bar chart (collected, target met, target tick; days off muted). Online; the last answer per month is kept and shown offline with its time.
- Leaderboard (`/leaderboard`, FR-REP-005): only when the admin turns on `reports.leaderboardVisibleToStaff` (default off; the server answers 403 otherwise). Today / this month; metric chips (collected, visit credit, promises kept, target achieved); my row highlighted; ties share a rank; staff with too few days present are listed apart as not ranked. Reached from the Me tab and the rank card.

### Changed
- The branch settings `dailyTargetPoisha` / `dailyVisitTarget` are no longer read: targets are dated records on the server (contract 1.10.0).
- Checked against the field-api 1.10.0 contract: visit targets are numbers (a target of 12.5 is kept, not cut to 12) and the leaderboard list is read from `items`.
- Tests: targets and reports flow tests (target on pull and day off, visit credit weight, month online then cached offline, leaderboard ties and hidden, month arithmetic); screenshots 22-performance, 23-leaderboard; Today and Me screenshots updated.

## [0.6.0] — 2026-11-16

### Added
- Contract pinned to field-api 1.9.1 (co-work 1.9.0; bootstrap of today's working state 1.9.1, handled by the existing generic pull path).
- Co-work (FR-CW-001…005, owner request 2026-11-16), module flag `module.cowork`, permission `cowork.use`:
  - Ask colleagues of the same branch to work together today (`/cowork`): colleague list from `GET /cowork/colleagues` with "on duty", "not on duty", "in another group" and "in this group"; pick up to the free seats (`cowork.maxMembers` counts everyone, including me); optional note. Online only (ADR-M08 exception, like handovers): a partner must see the answer at once. One idempotency key per send, reused on retry.
  - Invitations arrive on pull (entity `cowork_session`) and show on Today with Accept / Reject; errors say what happened (no internet, already in another group, group ended, limit reached).
  - Today shows my group: members with a tick or "waiting", today's co-work visit count, Ask more, Leave (with a confirmation). When off duty and in no group, Today offers "Work with a colleague". Me tab entry with the invitation count.
  - Visits: when I have at least one accepted partner and am on duty, the visit screen shows a "Co-work visit" switch (on by default) naming the partners. The visit then carries `coWorkSessionId`; this works offline because the session is stored on the phone. The server decides who took part (members accepted at check-in) and its `coWork.participantIds` replace our estimate on pull; a claim the server cannot confirm comes back as a single visit.
  - Partners' joint visits arrive on pull and count for me. The customer timeline marks joint visits with a "Co-work" chip, "with …" names and "recorded by …" for a partner's record.
  - Today's visit metric counts my visits plus joint visits I took part in, with a "N co-work" line; others' visits on my customers no longer count (bug fix). Target credit (`cowork.visitCredit`) and money are server-side: collections always belong to the recorder only.
- Database schema 4: table `cowork_sessions`; `visits.user_id`, `visits.co_work_session_id`, `visits.co_work_participant_ids_json`. Migration tests from schema 1, 2 and 3.
- `VisitService` (provider) behind `recordVisit`, so visit saving is testable without widgets.
- Tests: co-work flow tests (invitation, offline answer refused, joint visit offline then sent, idempotent request, member limit, partner visit credit, leave ends a group of two, work-out leaves, already in a group); screenshots 18–21.

## [0.5.0] — 2026-11-16

### Added
- Map filters and list view (FR-M-024, owner request 2026-11-16). The map has multi-select filter chips (due today, overdue, promised today, tagged, likely bad), each with its count; a customer shows when it matches any selected filter, and a clear chip resets them. A Map/List toggle switches to a list of the same filtered customers, nearest first with distance from the last GPS fix; customers without a pin go last. Both work fully offline from the local database; only map tiles need the network. The choice of filters and view is kept while the app is open.
- Tests: filter and distance-order flow test; screenshots `16-map-filtered`, `17-map-list`; `07-map` updated.

## [0.4.0] — 2026-11-16

### Added
- Contract pinned to field-api 1.8.0.
- Attendance photo (FR-ATT-001, owner request 2026-11-16): work-in, break start, break end and work-out open the front camera, and nothing is recorded without the photo (camera only, no gallery). Server settings (contract 1.8.0, resolved per branch): `attendance.selfieRequired` is the master switch (default on) and `attendance.selfieEvents` lists the events (default all four). The server never rejects an event without a photo; it flags the day `no_selfie`, so the app enforces the camera step. The photo is watermarked (time, event, staff code, GPS) and uploaded as media kind `selfie`.
- Outbox state `held`: a mutation saved on the phone but not sent until its photo is confirmed, then released with `selfieMediaId`. Duty status changes on the phone right away. Each attendance event depends on the previous one of the day, so the server always receives them in order. Held items count as unsynced (sign-out guard, sync centre).

### Changed
- OD-12 amended by the owner: the selfie is no longer optional at work-in only. See `08-decisions.md`.

## [0.3.0] — 2026-11-16

### Added
- Pin correction (FR-CUS-008): staff can set or correct a customer's map location. Open it from customer detail ("Set location" when there is no pin, "Correct location" under More) or from the map's "N without location" chip. The phone's GPS fix is checked as the server does (accuracy ≤ 30 m, no mock location, inside Bangladesh), a camera photo is required (kind `location_proof`), and a note is optional. Saved offline: the proposal waits on the phone until its photo is uploaded, then the `location_proposal` mutation is sent with `photoMediaId`. The pin itself changes only after a manager approves it and the customer syncs back. Customer detail shows "waiting for manager approval" until then.
- Proposal status from the server (contract 1.7.0): `location_proposal` arrives on `/sync/pull` when created and when a manager decides. A rejection shows on customer detail with the manager's reason and a tap to send a new one; an approval clears the line (the new pin arrives as a customer change).
- Database schema 3: `location_proposals.decision_reason`, with migration tests from schema 1 and 2.

### Changed
- Contract pinned to field-api `openapi.yaml` 1.7.0.

### Not done
- `GET /location-proposals/mine` (for a reinstalled phone) is not called yet; bootstrap does not snapshot proposals, so after a reinstall older proposals show only when the server next changes them.

## [0.2.0] — 2026-11-15

### Added
- Phase 2 location tracking (FR-M-011, FR-LOC-*): runs only while on duty (work-in to work-out, breaks included) and at most 3 h after the shift end; visible foreground notification plus a Me-tab status card; adaptive sampling by speed (still / walking / bicycle / vehicle) from `location.sampling` and the server's `nextSampling`; phone-side filters (accuracy, future time, duplicates, over 120 km/h); queue capped at 20,000 points (oldest stationary points dropped first); uploads in batches of 500 every 2 min or at 100 points, rows deleted only after the server confirms; heartbeat every 15 min.
- Switchable tracking provider (ADR-M11): free (geolocator foreground service) now; a paid SDK slot behind the same interface. The admin setting `location.trackingProvider` picks the provider at runtime; if `paid` is chosen but this build does not include it, the app uses free and says so (Me tab and heartbeat).
- Visit suggestion on Today after 5 min within 60 m of a customer pin not visited today ("Record visit" / "Not now").
- Call logging (FR-M-014): after a call the app asks how it went and records a `contact_attempt` offline (phone index only, never the number); shown on the customer timeline.
- Database schema 2: `contact_attempts` table and a `location_queue (t)` index, with a v1 → v2 migration test.

### Changed
- Contract pinned to field-api `openapi.yaml` 1.5.0 (adopted 1.2.0: `geo: null` + `geoUnavailableReason` replaces the 0/0/99999 stop-gap; `contact_attempt` mutation entity; location ingest and heartbeat). 1.5.0: heartbeat declares `trackingProvider` / `trackingProviderFallback`; a push result `rejected` with `retryable: true` now stays queued with backoff instead of going to Problems.
- Location primer text: "While using the app" is enough; the app does not request background location (ADR-M12).
- Today: a hidden extension card no longer leaves an empty gap.
- Demo and test builds use a fake tracker (no real GPS stream).
- Android `compileSdk` 37 (needed by `flutter_local_notifications` and `androidx.core` 1.19; the CI APK build failed on 36). `targetSdk` unchanged. CI builds with JDK 21 (Android lint crashed on 17).

### Not done / known gaps
- Server location module (ingest, heartbeat) is not built yet in field-api; until then those calls fail quietly and points stay queued on the phone.
- No battery level in the heartbeat: `battery_plus` conflicts with `connectivity_plus` 7.3.2 (dbus version); revisit when either updates.
- Free provider limits: no activity recognition (speed is used), no restart after a phone reboot (tracking resumes when the app is opened while on duty), more exposed to OEM battery savers.
- Note editing (PATCH /notes/{id}, 1.3.0) not built yet.
- Nothing in this release is verified on a real phone yet (see `07-test-plan.md §3`).

## [0.1.0] — 2026-11-15

### Added
- Flutter project (Dart 3.14, Flutter 3.50), Material 3 theme from design tokens with bundled Inter, Noto Sans Bengali and JetBrains Mono; light, dark and high-contrast; Bangla default with English.
- Core: encrypted drift database (sqlite3mc), dio client with auth refresh (single flight) and 426 version gate, Dhaka clock with server offset, money / Bangla digits / amount in words, permission and flag snapshot, feature manifests with extension points.
- Offline sync engine: outbox (UUIDv7 once at save), batches, backoff with jitter, dependsOn, conflict and rejection handling, pull cursor with 410 re-bootstrap, sync centre.
- Features: auth (login, password change, PIN, app lock, lock-out after 5 PINs keeping data), onboarding (consent, permission primer, bootstrap), Today, customers (list, filters, search, detail, plans, schedule, timeline), map, collections (3-step flow, hold to confirm, receipt blocks with offline fallback, receipt image share), cash (meter, deposits), visits with camera photo and media queue, notes, promises with 09:00 local reminder, tags with reason, incoming handovers (online-only decision), attendance, Me and settings, sign-out blocked while anything is unsent.
- Demo mode with a fake field-api and 36 Barishal sample customers.
- Tests: 30 unit and flow tests (formatting, Dhaka dates, collection and attendance rules, router gates, offline sync including replay, conflict, rejection, 410, 426, photo de-duplication, sign-out guard) and 12 screen screenshots.

### Contract gaps found (reported to field-api, contract not changed)
- `SyncChange.data` has no per-entity schema; the app assumes the resource schemas (customer → CustomerDetail, etc.).
- `GeoFix` is required on collection / visit / attendance but there is no way to say "no fix"; without a fix the app sends lat 0, lng 0, accuracyM 99999 plus the `no_location` flag as a stop-gap; the contract should allow `geo: null`.
- `CustomerListItem` lacks `installmentPoisha`, `overduePoisha`, `areaName` used by Today and the list.
- No `contact_attempt` mutation entity for FR-M-014 (call logging).

## [0.0.0] — 2026-11-15

### Added
- Initial specification: role analysis, requirements subset + app-only FR-M-001…023, Material 3 design guide with shared design tokens v1.0, architecture (features, manifest, extension points, offline sync engine, folder tree), local SQLite data model, test plan with manual device checklist, ADR-M01…M08, roadmap.
- Contract baseline: field-api `openapi.yaml` 1.0.0-spec.

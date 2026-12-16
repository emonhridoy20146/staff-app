# 09 — Progress (staff-app)

Legend: ✅ done and covered by automated tests or screenshots · ◐ partly done · ☐ not started. Nothing is yet verified on a real Android device (see `07-test-plan.md §3`).

Phases match `field-api/docs/09-progress.md`. Start each phase against the Prism mock of `openapi.yaml`.

## Phase 0 — Foundations
| Item | Status |
|---|---|
| Project, flavors, CI (analyze, fos_lints, tests, goldens, APK build), signing via CI secrets | ◐ project, env flavours, CI builds the live APK (artifact `staff-app-live-apk`); fos_lints not written |
| Live test server build without flags: `config/live.env` + Android Studio run configurations (ADR-M16) | ✅ 0.10.1, guard test; first login on a real phone against the live server pending |
| Theme: tokens, ColorScheme, StatusColors, typography with bundled fonts, high-contrast mode | ✅ |
| Core: drift + SQLCipher, dio + interceptors, clock with server offset, format (money/digits/words) | ✅ (sqlite3mc, see ADR-M02 amendment) |
| Auth: login, refresh, change password, PIN/biometric, app lock, version gate | ◐ biometric not yet |
| Feature registry, permissions & flags services, shell with bottom nav | ✅ |
| Sync engine skeleton (outbox, push/pull, bootstrap) with unit tests | ✅ |
**Acceptance:** M-E1 (without customers), M-E8; goldens for theme in bn/en light/dark; analyze + lints clean.

## Phase 1 — MVP
| Item | Status |
|---|---|
| Customers (list, search, filters, detail, timeline), Map with pins and sheet | ✅ (tile cache not yet) |
| Home "Collected today": collected (cash / mobile), count, deposited today, cash in hand from the local DB; branch bar 3/5 + 2/5; second phone edit / remove only with `customer.phone.change` (super admin), others "Request change" (FR-M-102) | ✅ 2026-12-05 unit and widget tests; ☐ real phone check; ☐ needs field-api PR 102 deployed |
| Search by invoice number and by mobile typed with spaces / Bangla digits; one-time offline re-index (FR-M-076, schema 19) | ✅ 2026-11-26 unit and migration tests; ☐ real phone check on an upgraded install |
| Returned invoices hidden: deleted on pull from `returnedPlanIds`, customer and unsynced work kept, search text rebuilt (FR-M-080, contract 1.50.0) | ✅ 2026-11-26 unit and flow tests |
| Returned invoices shown, never counted: own table, "Returned invoices" section with payments, timeline marks, "ফেরত পণ্যের customer" marker on every list and pin, only-returned rows and pins do not open, returned numbers found by search; tokens v1.4, schema 21 (FR-M-085, contract 1.53.0) | ✅ 2026-11-26 unit, migration, flow tests + screenshots (bn/en, light/dark, 1.3); ☐ real phone check |
| Promise cycles: the broken list (broken + partial, carried across months), Home filter / summary count / card, Promise button with badge, Promise screen (ভাঙা · আজ · আসছে · সব), customer Promise history and full history screen, row markers (FR-M-086, contract 1.54.0, schema 22) | ✅ 2026-11-30 unit, migration, flow tests + screenshots (bn/en, light/dark, 1.3); ☐ against the real 1.54.0 server once deployed; ☐ real phone check |
| Staff side: who made each promise ("আমি" / "Name · code") on the Promise screen, Home card and history; the broken list covers the whole branch; invoice numbers highlighted on the customer page (owner request 2026-12-03) | ✅ 2026-12-03 flow tests + goldens; ☐ real phone with a colleague's broken promise |
| Edit a field-added second phone number: pencil, prefilled dialog, one queued `customer_phone_edit` mutation; ERP numbers read-only with a note (FR-M-102, contract 1.70.0 pinned) | ✅ 2026-12-05 unit + flow tests (CI); ☐ real phone check |
| Invoice card shows invoice date, expiry, next installment (date + amount left) and missed lines (count + amount) without opening it (FR-M-103) | ✅ 2026-12-09 unit + widget tests (bn/en, Dhaka midnight); ☐ real phone check |
| Receipt shows the invoice's total bill, today's payment and the field-calculated due after it ("ERP তে আপডেট হলে চূড়ান্ত"), in the shared image and PDF too; Done goes to the customer's page without a duplicate (FR-M-105, schema 27) | ✅ 2026-12-09 unit + widget (bn/en) + navigation + migration tests; ☐ real phone check |
| Who promised (latest.maker with branch, owner when different) and who paid (collector, ERP registeredBy) in the promise history; contract 1.64.0 with a fallback for older servers (owner request 2026-12-03) | ✅ 2026-12-03 flow tests + goldens; ☐ against the live server once it runs 1.64.0 |
| Customer secondary address: ERP + second address on the customer page and every row, add once offline, ask to change / remove with a reason, office change online, history, Admin approvals, decided push (FR-M-101, contract 1.65.0, schema 26) | ✅ 2026-12-03 unit, flow, widget, migration tests and goldens; ☐ real phone check against field-api 1.65.0 |
| Where a visit was recorded: fix only on duty (off duty `off_duty`, never blocked); Admin → ভিজিট with distance from the pin, map snippet of point + pin, route of the day (FR-M-108, field-api 1.81.0) | ✅ 2026-12-09 unit + flow tests (`test/flows/admin_visits_test.dart`); ☐ real phone check |
| New assignments: `customer.assigned` push (tap → customer or my list) + slim Home line for the last 7 days (FR-M-104, field-api 1.78.0) | ✅ unit + widget; ☐ device check |
| Attendance screen: the month under the duty header (every date: in / out / breaks / late / absent / leave / holiday / weekly off; future dates muted; arrows + swipe; offline cache with "অফলাইন — শেষ আপডেট"), rule texts removed (FR-M-107, field-api 1.80.0) | ✅ unit + widget; ☐ device check |
| Sync centre: every waiting item and every problem opens its full details; a refused non-money item can be deleted by hand (kept as `discarded`) (FR-M-111, ADR-M62) | ✅ 2026-12-12 unit tests (`test/core/sync_discard_test.dart`); ☐ real phone check |
| Refresh race (409, field-api 1.86.0): one retry with the stored token, never a sign-out (FR-M-114) | ✅ 2026-12-13 flow test; ☐ against field-api 1.86.0 when deployed |
| Photo that cannot be stored: nothing saved, the person told (FR-M-126) | ✅ 2026-12-12 flow tests; ☐ on a phone with full storage |
| Reopened promise gets its reminder back after a refusal (FR-M-127) | ✅ 2026-12-13 flow test; ☐ on a phone |
| Full resync (410) removes customers that left my scope (FR-M-128) | ✅ 2026-12-13 flow tests; ☐ on a phone after a long offline period |
| Office lists read every page: visits, promises, inbox (FR-M-129) | ✅ 2026-12-13 unit test; ☐ on a branch with more than 100 visits a day |
| Attendance month shows every past day, absent included (FR-M-130) | ✅ 2026-12-13 flow tests; ☐ on the owner's phone with a real month |
| Office users reach all notices with read counts (FR-M-131) | ✅ 2026-12-13 flow tests; ☐ adopt `GET /broadcasts/{id}` and the broadcast snapshot (field-api 1.93.0) |
| Useful, visible duty notification (FR-M-132) | ✅ 2026-12-13 JVM + flow tests; ☐ on Xiaomi / Samsung / Pixel (07-test-plan) |
| Me tab regrouped into sections (FR-M-133) | ✅ 2026-12-13 flow test + golden; ☐ owner review on the phone |
| Admin route shows GPS-off and silent times (FR-M-134) | ✅ 2026-12-13 flow tests |
| Admin tasks: check, verify / reject / cancel, new task (FR-M-135) | ✅ 2026-12-13 flow + unit tests |
| Admin requests: lists with counts, assign / forward / resolve / close / reopen, comments (FR-M-136) | ✅ 2026-12-13 flow + unit tests |
| Admin attendance month summary from the board, opening the person on that month (FR-M-137) | ✅ 2026-12-13 flow + unit tests |
| Admin: move a staff member's customers to another, confirmed with the count and both names (FR-M-138) | ✅ 2026-12-13 flow + unit tests |
| Admin: a staff member's daily target, its history, set or back to the branch default (FR-M-139) | ✅ 2026-12-13 flow + unit tests |
| UX quick wins: sync names, retry, plurals, steady customer query (FR-M-140) | ✅ 2026-12-13 unit + flow tests |
| Tracking reliability: break pause, ≤ 500-point batches, set-aside and capped buffer, work-in hold and retry, no loss between buffer and upload, one collector, Transsion guide (FR-M-141) | ✅ 2026-12-13 JVM + flow tests; ☐ device checks in 07-test-plan §3 |
| One map for every map: server map config + OSM fallback, attribution, tile cache, clustering, offline map settings (FR-M-142) | ✅ 2026-12-13 unit + flow tests; ☐ a real provider key (Barikoi / MapTiler) on a phone; ☐ "Download my area" against a provider that allows it |
| Fix accuracy shown everywhere (good / weak / poor / unknown with ±m, never ±1 000 m), best fix within the same timeout, accuracy-aware near the pin, server `pinCheck` stored and shown, `deviceGeo.fixAt`, distances only on duty (FR-M-143, schema 30, contract 1.96.0, ADR-M66) | ✅ 2026-12-13 unit, migration and flow tests; ☐ indoor / outdoor device checks in 07-test-plan §3 |
| Precise location step in the duty gate; native `precise` on state events, precise/approximate switch reported (FR-M-144) | ✅ 2026-12-14 unit + widget tests, Kotlin unit tests; ☐ Android 12+ phone: choose "Approximate", work in, see the step, fix it from the dialog and from settings |
| Home v3.1: done today folded "হয়ে গেছে (N)", day line, posted/pending apart, next customer on duty (FR-M-145..147) | ✅ 2026-12-14 unit + flow tests; ☐ phone: a real day (collect, visit, promise) and the next card while walking |
| Problem cards: what happens next (`resolutionHint`), office alerted at (`notifiedAt`), keep the receipt (FR-M-148, schema 31) | ✅ 2026-12-14 unit + flow + migration tests |
| Problem cards: call the manager (phone shared) or ask in the app (FR-M-153, contract 1.105.0) | ✅ 2026-12-14 flow tests; ☐ phone: the call opens the dialler |
| Office collections: stage figures apart, rows by collector with posted/waiting, waiting age (FR-M-154) | ✅ 2026-12-14 unit + flow tests |
| Live staff: one row per person, problems first, call only on duty (FR-M-155) | ✅ 2026-12-14 flow tests |
| Approvals: empty parts hidden; leave with days taken this year and overlaps (FR-M-156) | ✅ 2026-12-14 flow tests |
| Invoice payments: next installment marked, ERP payments with their installments, pending apart (FR-M-157) | ✅ 2026-12-14 unit tests; ☐ phone: a real invoice with part payments |
| Manager Home: "দল আজ" team card (FR-M-160) | ✅ 2026-12-15 flow tests; ☐ manager goldens in CI |
| Office hub "এখনই দেখুন" strip with counts (FR-M-159) | ✅ 2026-12-15 flow tests |
| Pin screen: suggested address line (FR-M-161) | ✅ 2026-12-15 flow tests |
| Due today / overdue by next due date and today, not a stale pull badge (FR-M-162) | ✅ 2026-12-16 unit + Home flow test (pull-to-refresh next morning); ☐ field-api: re-send rows whose due status changes at midnight |
| Pull runs despite a refused push; skipped records fetched again; one fresh snapshot after the update (FR-M-163) | ✅ 2026-12-16 flow + bootstrap tests |
| Dashboard figures open their list (FR-M-158) | ✅ 2026-12-15 flow test |
| Cash in hand: own customer names and whole receipt numbers (FR-M-149) | ✅ 2026-12-14 flow test |
| Bangla times without AM/PM (সকাল/দুপুর/বিকেল/সন্ধ্যা/রাত); server phones in the chosen digits (FR-M-150) | ✅ 2026-12-14 unit + flow tests; ☐ screenshot goldens regenerate in CI |
| One sync chip: offline with "ফোনে N", problems with an offline icon, 48 dp target (FR-M-151) | ✅ 2026-12-14 flow test |
| Bangla UI glossary + check (no new English in Bangla strings); HR words untouched (FR-M-152) | ✅ 2026-12-14 tool + unit test; ☐ owner: promise / প্রতিশ্রুতি and হাজিরা / উপস্থিতি |
| Refused promise marked and undone on the phone, its reminder cancelled (FR-M-125) | ✅ 2026-12-12 flow tests; ☐ re-schedule the reminder of the promise that is open again |
| Sync answers read item by item; customers that left are removed once their unsent work is sent (FR-M-124) | ✅ 2026-12-12 unit + flow tests |
| Admin collections: server total + "first page only" note (FR-M-123) | ✅ 2026-12-12 flow test; ☐ same note on the other admin lists |
| Admin decisions: sending overlay, decided rows collapse, hub counts refresh, password dialog safe (FR-M-122) | ✅ 2026-12-12 admin flow tests |
| New-assignments screen with exactly the N customers; "not on this phone" page with fetch (FR-M-121) | ✅ 2026-12-12 widget flow tests |
| Sync centre waiting = only unsent (refused under Problems); tasks done offline leave the open count (FR-M-120) | ✅ 2026-12-12 unit + flow tests |
| Last known GPS only when ≤ 2 min old; attendance location dialog with the fixing step; daily clean-up of sent rows and old photo files (FR-M-119) | ✅ 2026-12-12 unit tests; ☐ indoors on a cheap phone |
| Tracking stops by itself 3 h after the shift, also with the app closed; no restart after it (FR-M-118) | ✅ 2026-12-12 Dart + Kotlin unit tests; ☐ manual on a phone: work-in, swipe the app away, check the duty notification goes 3 h after the shift end |
| "Pending in ERP" = server + unsent (goes down after posting); cash in hand from the push answer too (FR-M-117, contract 1.83.0) | ✅ 2026-12-12 flow tests (`test/flows/pending_erp_cash_test.dart`); ☐ against the live server |
| Payments that no longer count (deleted by the office, refunded, removed in the ERP): kept, struck through with the reason, out of the totals (FR-M-116, contract 1.82.0, schema 29) | ✅ 2026-12-12 unit + flow + migration tests; ✅ deposit line "of which … no longer counts" and the `collection.reversed` / `collection.voided` notice (pull + open the receipt); ☐ against the live server |
| A visit photo no longer leaves a refused "visit" in Problems; visit + note saved together; photo errors never hang the Save button (FR-M-112) | ✅ 2026-12-12 flow tests (`test/flows/visit_photo_flow_test.dart`); ✅ 2026-12-12 `visit_photo` (contract 1.83.0) sent, old refused links re-sent once; ☐ a photo visit against the live server |
| Admin approvals load with a spinner on a slow line (no error boxes); a failed decision is said in a dialog over its sheet (FR-M-099) | ✅ 2026-12-12 flow tests (`test/flows/admin_ops_flow_test.dart`) |
| "Today" moves on at Dhaka midnight while the app stays open (`businessDateProvider`; Home date, collected today, promises, target, attendance) (FR-M-113) | ✅ 2026-12-12 flow tests (`test/flows/midnight_rollover_test.dart`); ☐ a phone left open overnight |
| Deposit screen: cash in hand stays right after a deposit or a collection is sent (the server list is asked again when the phone's figure moves) (FR-M-049) | ✅ 2026-12-12 flow test (`test/flows/cash_in_hand_offline_test.dart`) |
| Customer list read through indexes (schema 28), search by +880 numbers, Navigate with a fallback and a message (FR-M-115) | ✅ 2026-12-12 unit + migration tests; ☐ timing on a real phone with a large branch |
| Sync reliability: owners of uploaded photos always released (also after an interrupted run), no sign-out on an unanswered refresh, late work sent after a failed run, result handlers isolated, no retry of a refused deposit (FR-M-114) | ✅ 2026-12-12 unit + flow tests; ☐ a bank deposit with slip on a real weak line |
| Deactivated account / removed phone: session ends at once with a bn/en reason, unsynced queue kept and sent after re-activation (FR-M-110, field-api 1.79.0) | ✅ 2026-12-09 flow + widget tests (`test/flows/access_revoked_flow_test.dart`); ☐ real phone check |

| Attendance events sync at once (backoff cleared, all queued photos uploaded) and check-out says whether everything is uploaded, with retry; reconnect clears backoff (FR-M-103, owner 2026-12-09) | ✅ 2026-12-09 flow + widget tests (`test/flows/attendance_flush_test.dart`); ☐ real phone check offline → online |
| Second address in its own bordered card (FR-M-101, owner 2026-12-05); second phone edit blocked: no field-api change-phone endpoint | ✅ card + flow test; ☐ field-api change-phone endpoint |
| ERP changes reach the phone: Home and customer list pull with `fresh=true` and a result line, Home header "ERP আপডেট …", customer page pull via `GET /customers/{id}?fresh=true` with ERP/cache age, data-only "sync" push handler with a 15 s gate (FR-M-088, contract 1.56.0) | ✅ 2026-11-30 unit and flow tests; ☐ FCM transport (needs the Firebase project, D-1); ☐ against the real 1.56.0 server once deployed; ☐ real phone check |
| Bad-tag customers framed by reason colour on every customer row, the customer page header and the tag sheet; runaway visits shown the same way; tokens v1.3 (FR-M-081, ADR-M44, schema 20) | ✅ 2026-11-26 unit, migration and widget tests + screenshots (`goldens/tags/`); ☐ real phone check in sunlight; ☐ tags set by others keep the generic colour until that customer is next sent (ADR-M44 open point); ☐ admin-web to adopt tokens v1.3 |
| Map filters (multi-select) and Map/List toggle with distance | ✅ 0.5.0, flow test + screenshots |
| Co-work: ask / accept / leave (online), Today and Me cards, joint-visit switch, partner visits, single/co-work split (contract 1.9.0) | ✅ 0.6.0, flow tests + screenshots; two-phone check pending |
| Today screen with priorities and progress | ✅ |
| Collect flow, receipt blocks, receipt share image | ✅ |
| Cash: position, limit, deposits with slip, end-of-day closing | ◐ slip photo and closing not yet |
| Visits with camera, media queue | ✅ |
| Photo uploads fixed (UTC `capturedAt`), queue with reasons and Retry in the sync centre (FR-M-069, schema 17) | ✅ 2026-11-23 flow + widget tests; ☐ real phone check against field-api (cloudinary) |
| Attendance diagnostics from the phone: `selfiePending` on events with a queued selfie, `deviceState` on every push / pull, photos retried on network back / app open / resume, stuck photos under Problems with Retry (FR-M-089, contract 1.57.0) | ✅ 2026-11-30 unit + flow + widget tests (`test/flows/attendance_diagnostics_flow_test.dart`); ☐ against the real 1.57.0 server once deployed; ☐ real phone check (battery value, GPS off) |
| Possible customers (prospects): Me entry, list with status and maker, add offline with optional on-duty location, edit own until sent (FR-M-073, schema 17) | ✅ 2026-11-23 flow + widget tests, contract 1.45.0; ☐ real phone check |
| Staff requests: new form (Me + customer page, area manager / super admin, camera photos, offline), my list with filters, assigned to me, timeline with offline comments, reopen, alerts on office steps (FR-M-075, schema 18) | ✅ 2026-11-24 unit, flow, widget (bn/en, 1.3) and migration tests, contract 1.48.0 (reopen online only); ☐ real phone check against field-api |
| Login refusals in their own words: new phone waiting for approval (info + retry), too many wrong passwords with the unlock time, another user's unsent data, other 403 code (FR-M-074, ADR-M37); device id rule unit-tested (FR-M-060) | ✅ 2026-11-24 unit + widget tests bn/en; ☐ real phone check against field-api |
| Promise follow-up: "New promise (follow-up)" on a broken promise, attempt chain on the timeline, Home card of broken promises without follow-up (FR-M-072) | ✅ 2026-11-23 flow + widget tests, contract 1.45.0 (`followUpOf`, `followUpId`, `attempt`); ☐ real phone check |
| No attendance for super admin (`attendanceRequired`, FR-M-070) | ✅ 2026-11-23 tests, contract 1.45.0; ☐ real phone check with a super admin |
| Notes, promises, local reminders | ✅ |
| Tags (with reason), pin correction proposals | ✅ tags; pin correction in 0.3.0 (flow test + screenshots); map pin screen in 0.8.0 (contract 1.11.0: map moves under a fixed pin, typed coordinates, optional photo, set at once for customers without a location; flow + widget tests, screenshot) |
| Attendance: work-in/out, breaks, summary | ✅ |
| Attendance photo at every event (setting `attendance.selfieEvents`) | ✅ 0.4.0, flow tests + screenshot; device camera check pending. 0.12.1: the event no longer waits for its photo (ADR-M19). 0.12.2: rough indoor fixes sent, a fix every 2 minutes on duty (ADR-M20) |
| Handovers incoming/outgoing | ◐ incoming done; outgoing (P4 staff-initiated) not yet |
| Notices from the office: list, detail, offline "পড়েছি" (`broadcast_ack`), Today banner, Me count (contract 1.12.0) | ✅ 0.9.0, flow tests + screenshots |
| Tasks from the office: list, detail with history, offline "কাজ হয়েছে" (`task_resolve_request`), Today card, Me count, sent-back reason (contract 1.20.0, flag `module.tasks`) | ✅ 0.12.0, flow + screen tests; lock-screen alert waits for FCM |
| Back at the root asks "close the app?" | ✅ 0.12.0, widget + app tests; device check in the manual list |
| Leave requests (ask, withdraw, status with reason), holidays of my branch, my shift; cached offline | ✅ 0.9.0, flow tests + screenshots |
| Guarantor on the customer page with one-tap call, logged offline as a guarantor call | ✅ 0.9.0, flow test + screenshot; device call check pending |
| Real ERP shape (contract 1.13.0): invoice numbers, products and serials, credit sales, frequency, late fees, rolled lines hidden, returned invoices not collectable, directions and risk grade, ERP method and collector on payments; database schema 7 | ✅ 0.10.0, unit + migration tests, screenshots 29-31; check with real ERP data once field-api runs in `live` mode |
| Same-day warning in the collect flow (one payment per installment invoice per day, OD-27) | ✅ 0.10.0, unit test + screenshot; device check pending |
| Whole branch on the phone, staff in several branches, branch on rows, whose customer it is, Today = own + unassigned (contract 1.19.0, schema 8) | ✅ 0.11.0, unit + migration tests; device check pending |
| Customer list reload (pull-down + top-bar button), auto-load when the tab opens empty, loading/failed empty states (FR-M-032); online/offline line on every screen | ✅ 0.12.3, flow tests |
| Whole-branch first load fixed (bootstrap read in the contract shape; one fresh snapshot after update); distance on Home from a fresh on-duty fix; same-day repeat visit warning (FR-M-032/005/035) | ✅ 0.12.4, unit + flow tests |
| Attendance hub screen (history, today status, break/end-work buttons, late warning, GPS banner); colored branch top bar + notification bell in shell; customer list visited/promised dot indicators; Today's Work history screen (visits + collections merged); quick-action tiles on Today screen (Attendance, Today's Work, Performance) | ◐ 0.12.5, widget tests pending; GPS double-notification known issue (ADR-M20, requires native fix) |
| Installment lines: partly paid keeps Overdue, late fee counted once, open installments per invoice (FR-M-036) | ✅ 2026-11-21, unit tests |
| Extra phone numbers: ERP / added marks, add several at once, offline (contract 1.23.0, FR-M-037) | ✅ 2026-11-21, unit + flow tests; device check pending |
| Work marks on every customer row and a "this month" card on the customer page (FR-M-038) | ✅ 2026-11-21, unit tests; offline-first 2026-12-03 (total + list from the phone, server list merged); device check pending |
| Home attendance mark, late warning and work-history link on Performance (FR-M-042) | ✅ 2026-11-21, unit tests; device check pending |
| Confirm a visit or collection recorded far from the customer's pin (FR-M-043) | ✅ 2026-11-21, unit tests; device check pending |
| Bell with what waits for the user: promises due today, new tasks, co-work requests, notices, handovers (FR-M-044) | ✅ 2026-11-21, unit tests; device check pending |
| Branch switch filters list, Today, map and collect picker together (FR-M-045) | ✅ 2026-11-21, unit test; device check pending |
| Customer list: paid / not paid this month filters with counts (FR-M-046) | ✅ 2026-11-21, unit test; device check pending |
| Duty hours, Friday break window, geofence and cash rule read from the server's real setting keys (FR-M-047) | ✅ 2026-11-21, unit tests; device check pending |
| Collection board: verified money, every branch, month and all time, crown on first place (FR-M-048, contract 1.26.0) | ✅ 2026-11-21, unit tests; device check pending |
| Cash on hand by collection: customer, invoice, receipt per line (FR-M-049, contract 1.27.0) | ✅ 2026-11-21, unit tests; device check pending |
| Receipt of any collection from Today's Work and the customer timeline (FR-M-050) | ✅ 2026-11-21, CI only; device check pending |
| Remove an added phone number from the customer page, online (FR-M-053) | ✅ 2026-11-21, CI only; device check pending |
| Same device id after a reinstall (ANDROID_ID); attendance restored from the server after a reinstall; no photo at breaks by default; 09:00–21:00 without shift data (FR-M-060, FR-M-061, ADR-M25, contract 1.36.0) | 🚧 2026-11-22, unit + flow tests; needs field-api 1.36.0; device check pending (reinstall on a real phone) |
| Customer page: reload button and pull down refresh this customer from the server (ERP figures, invoices, payments), then sync; offline says internet is needed and keeps the saved data (FR-M-063, ADR-M27) | 🚧 2026-11-22, flow tests (button, pull, offline, English); device check pending |
| Partial cash deposit: amount field, oldest-first lock (FR-M-059, contract 1.69.0) | 🚧 2026-12-05, unit + flow tests, CI pending |
| Deposit everything; collections of any method editable until deposited; locked after; refused deposit in Problems (FR-M-059, ADR-M24, contract 1.35.0, schema 14) | 🚧 2026-11-22, unit + widget + flow tests; needs field-api 1.35.0; device check pending |
| Bank deposit slip photo: camera only, required for Bank, held deposit released with `slipMediaId` after upload; thumbnail on the confirm and in the history (FR-M-065, ADR-M29) | 🚧 2026-11-22, unit + widget + flow tests; device check pending (camera, upload on a real phone) |
| Co-work: the requester can cancel; a group of one ends (contract 1.34.0) | ✅ 2026-11-22, CI only; device check pending |
| Visit outcome "পলাতক / Runaway" (FR-M-064, contract 1.41.0) | 🚧 2026-11-22, unit test; needs field-api 1.41.0 |
| Cash in hand: change or delete until deposited; other staff's work list; PIN progress (FR-M-058, ADR-M23, contract 1.32.0) | 🚧 2026-11-22, CI only; needs field-api 1.32.0; device check pending |
| Who did it: colleagues' visits, promises, collections and pins with the staff name; schema 12 (FR-M-057, ADR-M22) | 🚧 2026-11-22, CI only; needs field-api 1.31.0; device check pending |
| One on-duty notification instead of two (FR-M-056, ADR-M21) | ✅ 2026-11-21, CI only; **device check needed** |
| Receipt as a PDF from the success and receipt screens (FR-M-055) | ✅ 2026-11-21, CI only; device check pending |
| Installment detail like the ERP: paid on, days late, missed, payments per line; schema 11 (FR-M-054) | ✅ 2026-11-21, CI only; device check pending |
| Invoice total of the customers in view on the list header (FR-M-052) | ✅ 2026-11-21, CI only; device check pending |
| Overtime and break-over-limit marks on the attendance history, schema 10 (FR-M-051) | ✅ 2026-11-21, CI only; device check pending |
| Small and big late, half days, today's late after work-in and on the attendance screen, my month with summary card and the rule from `rules`, offline from synced days, summary cached (FR-M-087, contract 1.55.0, schema 23) | ✅ 2026-11-30 unit, migration, flow and widget tests + screenshots (bn/en, light/dark, 1.3); ☐ real phone check; My performance uses the same late card and rules (follow-up 2026-11-30) |
| Notifications (FCM + centre), Sync centre & Problems | ◐ sync centre done; FCM transport (FR-M-091, 2026-11-30): token registration, `sync` / `tracking.*` routing in front and background, native wake receiver, channels — ✅ flow + Kotlin tests; ☐ on a real phone with the live Firebase project |
| Onboarding: consent, permissions primer | ✅ |
| Customer list invoice-type chips (কিস্তি / বাকি বিক্রি, AND with status chips) and row labels (cash "নগদ" label, contract 1.44.0, unknown kinds as cash); header type counts (FR-M-066) | ✅ 2026-11-23 unit + repository + flow tests; ☐ real phone check |
| Home row in four lines with a Collect button, no FAB, "promised by"; online mark in the top bar (FR-M-067) | ✅ 2026-11-23 flow tests; goldens re-rendered |
| "This month" says who did the visit, payment, promise; larger tonal back button (FR-M-068) | ✅ 2026-11-23 contract 1.44.0 activity (newest + "+N", office, pending apart) with the phone's names as fallback; schema 16; unit + migration tests |
| Customer reload `VALIDATION_FAILED`: body-less POSTs no longer say `Content-Type: application/json` (FR-M-063) | ✅ 2026-11-23 unit test |
| Customer page address: blank ERP address falls back to detailed address / area, else "no address" (FR-M-005) | ✅ 2026-11-23 unit test |
| No reload every few minutes: sync and distance fix every 15 min, online only; resume syncs only when stale | ✅ 2026-11-23 |
| Customer list in the Home row style with an arrow; compact collection card and duty card with a "বিস্তারিত" pill | ✅ 2026-11-23 flow tests; ☐ real phone check |
| Home redesign: header, summary card with KPI tiles, one card style, toned section headers, skeleton loading; shadow tokens v1.2 (FR-M-004/005, ADR-M41) | ✅ 2026-11-26 widget tests + screenshots (bn/en, light/dark, 360 dp, 1.3); ☐ real phone check; ☐ admin-web to adopt `shadow` tokens |
| Home v2: filter chips with counts over the work list, role-aware scope, 3 × 3 quick-action grid from the manifests, alerts above the shortcuts (FR-M-082, FR-M-083, ADR-M45, tokens v1.3 `action.*`) | ✅ 2026-11-26 unit and widget tests + screenshots (bn/en, light/dark, 360 dp, 1.3); ☐ real phone check (one thumb, 2 GB phone with 300+ overdue) |
| Settings v2: six sections of uniform rows with icon, hint and current value; feature rows through `settingsRows` (FR-M-084) | ✅ 2026-11-26 widget test + screenshots (bn light, en dark, 360 dp at 1.3); ☐ real phone check |
| Pull to refresh on every data screen, audit table, table-driven widget test (FR-M-079, ADR-M42) | ✅ 2026-11-26 widget test |
**Acceptance:** M-E2…M-E7, M-E9, M-E10 green; manual device checklist (non-location sections) signed off on 4 OEM devices; pilot 5 staff × 2 weeks with zero lost/duplicate collections.

## Phase 2 — Location
LocationEngine spike (ADR-009) → duty-aware tracking, adaptive sampling, filters, queue, heartbeat, mock detection, OEM battery guide, visit suggestion. **Acceptance:** M-E11; battery ≤ 12 %/9 h; OEM checklist passed.

| Item | Status |
|---|---|
| Provider abstraction; free provider (geolocator foreground service); paid slot; admin setting switch with fallback (ADR-M11) | ✅ unit + flow tests (fake provider) |
| Duty-aware start/stop, shift end + 3 h limit, module flag | ✅ flow tests |
| Adaptive sampling, filters, 20,000 cap, batch upload, heartbeat | ✅ unit + flow tests; 0.10.2: points wait until the work-in is on the server (else refused as OFF_DUTY) |
| Mock flag sent with each point | ◐ sent; server decides |
| Visit suggestion (5 min / 60 m) | ✅ flow test; Today card |
| Tracking status card (Me) | ✅ screenshot |
| Call logging (`contact_attempt`) | ✅ flow test |
| OEM battery guide screen | ✅ screen; 2026-11-26 linked from the background set-up |
| Closed-app tracking: native service uploads with a points-only tracking token, renewed on app open < 12 h, cleared at duty end / logout, 401 notice in the notification (FR-M-077, ADR-M40, contract 1.49.0) | ✅ 2026-11-26 flow tests (Dart side, channel mocked); ☐ Kotlin side on a real phone (45 min closed-app check, `07-test-plan §3`) |
| Tracking that does not stop silently: native state events (GPS, permission, service start/stop, killed, boot, battery saver, mock) on `states` / POST /location/state, repeating GPS-off alert with one-tap enable, heartbeat fix when standing still, gate needs "Allow all the time" + GPS with guided steps, `tracking.requireLocationForActions` for visits / collections / promises / prospects, `geo` on promises, `tracking.wake` / `tracking.alert` through the push router (FR-M-090, ADR-M51, contract 1.58.0) | ✅ 2026-11-30 Kotlin JVM tests (`TrackingStatesTest`), unit + widget + flow tests (`test/core/action_location_test.dart`, `test/core/location_gate_test.dart`, `test/flows/tracking_watchdog_flow_test.dart`); ☐ real phone checks (`07-test-plan §3`); ☐ FCM transport (D-1) |
| My ERP records: ERP attendance month with its summary, weekly off with the work / off choice in its window, payslip with the deductions explained in days, advance, ERP target with what is left per working day; the feature hides itself while `erp.hrSync` is off and says so when the account is not joined to an ERP employee (FR-M-092, ADR-M53, contract 1.59.0) | ✅ 2026-12-01 unit (`test/features/hr_rules_test.dart`), flow (`test/flows/hr_flow_test.dart`) and 25 screenshots (bn/en, light/dark, 1.3); ☐ against the real 1.59.0 server with `erp.hrSync` on and a linked employee; ☐ real phone check (the off-day choice near the noon deadline, a month with a finalized payslip) |
| ERP HR screens come back after the office turns `erp.hrSync` on: a stored "off" is re-checked at start and after each sync (at most hourly), the HR sync feed turns it on, `erp_hr_off` is shown with its reason (FR-M-092 fix, owner report 2026-12-03) | ✅ 2026-12-03 flow tests with a frozen clock; ☐ real phone that had seen the link off |
| Admin override of an attendance day: "অ্যাডমিন পরিবর্তন করেছেন" with result, reason, who and when on hub / Today / My month; present days from `countedPresent`; today's estimate yields to the overridden server day; `attendance.overridden` push pulls, shows on the general channel and a tap opens that day (FR-M-093, ADR-M54, contract 1.60.0, schema 24) | ✅ 2026-12-02 unit + flow (`test/flows/attendance_override_test.dart`), migration 23 → 24, 5 screenshots (bn/en, light/dark, 1.3); ☐ against the real 1.60.0 server; ☐ real phone: tap from the background and from a killed app |
| Background set-up (battery optimisation, brand autostart with deep link) and on-duty health line on Today / Me (FR-M-078) | ✅ 2026-11-26 widget tests; ☐ deep links on Xiaomi, Oppo, Realme, Vivo, Samsung |
| Battery level in heartbeat | ☐ blocked (`battery_plus` dependency conflict) |
| Real-device checks (battery, OEM killing, reboot) | ☐ needs phones |
| Places on the map: long-press add, labels, own edit, move request, offline (FR-M-063, contract 1.38.0) | ✅ flow + widget tests; ☐ real phone check |
| Office users (place.manage) move a place at once, offline-first via `place_edit` + location; field staff still ask (FR-M-063, ADR-M30, contract 1.43.0) | ✅ 2026-11-23 flow + widget tests; ☐ real phone check against field-api 1.43.0 |
| Places on every map by zoom (none / square icon / icon + name), pin screen landmarks, all branches, Galachipa default centre (FR-M-063, ADR-M28) | ✅ 2026-11-22 widget tests; ☐ real phone check of the zoom steps |

## Phase 3 — Reports in app
My performance, targets progress, day route suggestion.

| Item | Status |
|---|---|
| Today progress against my daily target (amount + visit credit, day off) | ✅ 0.7.0, flow test + screenshots |
| My performance (month, cached offline, daily chart, rank) | ✅ 0.7.0, flow test + screenshot |
| Leaderboard (when visible to staff) | ✅ 0.7.0, flow test + screenshot; own Me entry 2026-11-23 (FR-M-071), widget test |
| Day route suggestion | ☐ |

## Admin in the app (FR-M-098, ADR-M55)
| Item | Status |
|---|---|
| Phase 1 monitoring: Admin tab gated by office keys, dashboard KPIs with "as of" and "pending in ERP", live staff map + tracking health, attendance board, day screen with the override (reason, confirmation, server errors) | ✅ 2026-12-02 unit (`test/features/admin_rules_test.dart`), flow (`test/flows/admin_flow_test.dart`) tests + screenshots (`goldens/admin/`, bn/en, light/dark, 1.3); ☐ against the live server with a super admin; ☐ real phone check |
| Phase 2 operations: inbox, collections review with void and conflict decisions, cash, promises, find, approvals (leave, pins, tags, phones), staff with phone health, targets (FR-M-099) | ✅ 2026-12-02 unit (`test/features/admin_ops_rules_test.dart`), flow (`test/flows/admin_ops_flow_test.dart`) tests + screenshots; ☐ against the live server; ☐ real phone check |
| Phase 3 HR and salary per staff member, HR data problems, notices (send, who read), audit log, feature flags, settings (read only), ERP and sync, staff account actions (FR-M-100) | ✅ 2026-12-02 unit (`test/features/admin_more_rules_test.dart`), flow (`test/flows/admin_more_flow_test.dart`) tests + screenshots; ☐ against the live server; ☐ real phone check |
| Offline vs server problem told apart (mobile data no longer "needs internet"), feature flags removed, hub regrouped (owner report 2026-12-03) | ✅ 2026-12-03 unit + flow tests, goldens; ☐ real phone on mobile data |
| Admin cache (schema 25): screens open at once with "as of", revalidate, ~60 s keep-alive, parallel user paging with progress (owner request 2026-12-03) | ✅ 2026-12-03 cache + migration tests; ☐ real phone with a large staff list |
| Pin approvals with a map preview and a full review (photo, method, mock, accuracy, move) (owner request 2026-12-03) | ✅ 2026-12-03 flow tests + goldens; ☐ satellite view (needs a satellite tile provider in app config); ☐ real phone |
| Live staff map: avatar + "name · branch" markers with clusters, legend, 60 s auto refresh, staff sheet (call, staff, attendance, route), route of a day with stops (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ real phone with many staff on the map |
| Attendance by month on the staff page (calendar, override marks, month log), day arrows to override any past day, an explanation without `attendance.override`, the push's day in one sentence on My month (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ against the live server's month range |
| Targets: monthly ERP (progress bars, expected-by-today line, pace, stale / not linked / HR off), set / remove with target.manage, daily field tab with month to date, HR card bars (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ against the live 1.63.0 server with ERP HR on |
| Hub counts (/admin/summary), If-None-Match / 304 on ETag routes, ERP-sourced overrides ("ERP: name", the ERP correction), month log from /attendance/overrides; staff note for ERP corrections (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ against the live 1.63.0 server |
| A staff member's work and ranking (day / month: visits, collections with pending in ERP and the ERP figure apart, promises, field work, attendance, places, drill-down) (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ against the live 1.63.0 server |
| First login: snapshot pages wait 75 s, retry with backoff, resume from a saved cursor; the app opens after the first page and the rest downloads in the background with a Home chip; failures in words (owner report 2026-12-03) | ✅ 2026-12-03 flow tests; ☐ first login on a real phone against the live server (2,400 customers) |
| First download never hangs on "সংযোগ হচ্ছে… ০%": a record the phone cannot store is skipped, any non-API failure ends the run as `APP_ERROR` with "আবার চেষ্টা" (owner report 2026-12-05, every fresh install) | ✅ 2026-12-05 unit tests; ☐ fresh install on a real phone |
| Readable settings (catalog: groups, labels, values in words, source, search, sheet) and audit (catalog groups, actor · branch → target, summary, diff sheet); contract 1.63.0 pinned (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ against the live 1.63.0 server |
| "Name · branch code" on every admin list from the cached staff directory (`/users/directory`, `since` deltas), the row's own code without user.view (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ a large real directory (5000 rows) on a phone |
| Needs attention with context (type in words, staff · branch, customer, amount, break count), open / snooze / handled sheet, Open / Snoozed; promises by customer (broken-promises report) (owner request 2026-12-03) | ✅ 2026-12-03 unit + flow tests + goldens; ☐ against the live 1.63.0 server |
| Home v3 (FR-M-106, owner request 2026-12-09): Deposit shortcut + screen, scroll to the picked section, broken list moved to the Promise screen (new promise + follow-up there), ERP age on the date line, Collected / Attendance tabs, shortcuts before alerts | ✅ 2026-12-09 flow tests + goldens; ☐ on a real 360 × 800 phone |
| Office promise list: who made the promise (FR-M-164) | ✅ 2026-12-16 flow test |

## Phase 4 — Premium (as approved)
Voice notes, offline map packs, Bluetooth printing, staff-initiated handover. (Broadcasts with acknowledgement and leave requests were brought forward to 0.9.0, owner request 2026-11-17.)

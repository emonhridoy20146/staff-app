# 07 — Test Plan (staff-app)

System journeys J-1…J-12 and the FR traceability matrix: `field-api/docs/07-test-plan.md`.

## 1. Automated
| Level | Tool | Focus | Gate |
|---|---|---|---|
| Unit | flutter_test + mocktail | domain rules (priority ordering, cash on hand incl. unsynced, receipt numbers, amount in words bn/en, Bangla digits, Dhaka dates, location filters, sampling profile selection, duty guard), sync engine state machine (all result types, backoff, dependsOn, 410 bootstrap), interceptors (refresh single-flight, 426) | 90 % on `domain/` and `core/sync` |
| DB | drift in-memory + schema migration tests | every migration from every released schema; outbox survives upgrade | CI |
| Widget | flutter_test, golden tests (bn/en × light/dark/high-contrast × font scale 1.0/1.3) | StatusBadge, MoneyText, CustomerTile, AmountKeypad, HoldToConfirm, Today, Collect flow | goldens reviewed |
| Contract | generated client compile + JSON fixtures from openapi examples parsed by models | drift with contract fails CI | CI |
| Integration/E2E | integration_test + Patrol on emulator (API 26, 30, 34) against staging + mock-erp | journeys below; airplane mode toggling via Patrol native | release gate |
| Lints | `fos_lints` (boundaries, no network in UI, no `DateTime.now()` in domain), `flutter analyze` | 0 issues | CI |

## 2. App journeys (Patrol)
| ID | Journey |
|---|---|
| M-E1 | First run: login → change password → PIN → consent → permissions primer → bootstrap 500 customers |
| M-E2 | Airplane mode: 3 collections (cash, bKash, Nagad) + 2 visits with photos + 1 promise → kill app → reboot emulator → network on → all synced once (server count check) |
| M-E3 | Duplicate tap on hold-to-confirm and network timeout mid-push → single server record |
| M-E4 | Conflict returned → Problems shows message → manager resolves (API) → app shows resolution after pull |
| M-E5 | Cash limit: exceed 80 % offline → banner; deposit everything (contract 1.35.0, FR-M-059): confirm names cash, mobile/bank and count; on-hand drops to 0 at once and the collections lock, offline too; a refused deposit shows in Problems and the collections are back in hand (`test/flows/deposit_flow_test.dart`). Bank (FR-M-065): Deposit disabled until a camera photo of the slip is taken (no gallery); the slip shows on the confirm and in the history; offline the deposit waits and goes with `slipMediaId` once the photo uploads (`deposit_slip_sheet_test.dart`) |
| M-E6 | Handover incoming accept → new customers appear; outgoing device keeps queued notes until synced |
| M-E7 | Permission `tag.set` revoked → tag action disappears after pull |
| M-E8 | Version gate 426 → update screen, queue intact |
| M-E9 | Promise reminder fires at 09:00 Dhaka (fake clock) offline |
| M-E10 | Work-in → break → over-break reminder → work-out summary lists unsynced items |
| M-E11 | (P2) Tracking only between work-in and work-out; mock provider flagged |

## 3. Manual device checklist (every release candidate)
Devices (minimum set): **Xiaomi Redmi (MIUI/HyperOS, 2–3 GB)**, **Samsung Galaxy A0x/A1x**, **Realme or Oppo (ColorOS)**, **Vivo (Funtouch)**, **one Android 8/9 device**, **one Android 14/15 device**.

**Install & onboarding**
- [ ] Visit place (FR-M-108): off duty record a visit → banner "ডিউটিতে নেই", saved without a location dialog; on duty → saved with a fix; Admin → ভিজিট shows "দূরত্ব X মি" and the sheet map with both points on tiles, "ম্যাপে রুট দেখুন" opens the route of that day.
- [ ] Live build (`Live API (release)` or `staff-app-live-apk`): no demo ribbon, login with a staff user from the admin panel, first sync pulls the staff's customers; a second phone on the same account waits for approval under Devices
- [ ] Fresh install, permissions primer, "While using the app" location flow works per Android version (no background permission asked)
- [ ] Battery optimisation guide opens the correct OEM settings page
- [ ] Closed-app tracking (FR-M-077): work in, swipe the app away, wait **45 min** (3× the access-token life) with the phone locked → the admin live map keeps moving; turn on airplane mode for 10 min and back → buffered points arrive; work out → no point after it, and the native prefs hold no `tracking_token`
- [ ] Tracking stops after the shift (FR-M-118): set the branch's shift end so that end + 3 h is a few minutes away, work in, swipe the app away, lock the phone → at end + 3 h the duty notification goes and no new points reach the admin map; reboot the phone → tracking does not start again
- [ ] Refused token (FR-M-077): revoke the device's tracking token in field-api (or wait past its expiry with the app closed) → the duty notification turns amber with "অ্যাপটি একবার খুলুন"; open the app → it renews, the line goes, buffered points upload
- [ ] Tracking reliability (FR-M-141): work in, turn on airplane mode for **1 h while moving** (walk or ride), then off → every point reaches the admin route; logcat / proxy shows `POST /location/points` requests of **≤ 500 points** each; the Me card shows no "set aside" or "removed" line
- [ ] Break (FR-M-141): start a break with `location.trackDuringBreak` off → the duty notification goes and the Me card says "বিরতি — লোকেশন বন্ধ"; end the break → the notification and the chip are back
- [ ] Kill during upload (FR-M-141): with a few hundred buffered points (airplane mode), turn the network on and force-stop the app within a second → after the next start all points are on the admin route (duplicates allowed, none missing)
- [ ] Work in with the network off, collect points for 10 min, then turn the network on (FR-M-141) → the points arrive after the work-in, none refused as OFF_DUTY
- [ ] Tecno / Infinix / itel (FR-M-141): the set-up screen shows the "Tecno / Infinix / itel" guide (Phone Master steps); the battery button opens Phone Master's auto-start screen
- [ ] Fix accuracy outdoors (FR-M-143): on duty under open sky, open Collect → review and a visit → the banner says "অবস্থান নির্ভুল ±… মি" (green, ≤ 50 m) and "গ্রাহকের পিনের কাছে" at a customer's pin; the saved work-in snack names the same grade
- [ ] Fix accuracy indoors (FR-M-143): deep inside a building (or with "Google location accuracy" off) → the banner says "মোটামুটি" / "অস্পষ্ট ±… মি" or "নির্ভুলতা অজানা" (never "±1000 মি"), with "তবুও সেভ করা যাবে"; the collection, visit, promise and work-in all save without any new dialog; the wait for the location is never longer than before (≤ 20 s collect, ≤ 10 s work-in)
- [ ] Near the pin (FR-M-143): standing ~200 m from a customer's pin with a rough fix → the far-from-pin question says "প্রায় … দূরে (অবস্থান ±… মি)"; "তবুও রেকর্ড করুন" saves; after sync the customer timeline shows the server's answer (e.g. "পিনের কাছে কি না নিশ্চিত নয়")
- [ ] Off duty (FR-M-143, ADR-M66): before work-in, Today and Customers show no distances and "ডিউটি শুরু করলে দূরত্ব দেখাবে"; the location indicator in the status bar does not light up from these screens; after work-in distances appear
- [ ] Deactivated account / removed phone (FR-M-110): with one collection queued offline, deactivate the user (or unbind the phone) in admin-web, go online → the app goes to login with the red reason banner (bn and en), location notification gone; the Problems/outbox count is unchanged after a restart; re-activate (or approve the phone) → same user signs in and the collection is sent once.
- [ ] Background set-up (FR-M-078) on Xiaomi/Redmi, Oppo, Realme, Vivo and Samsung: the detected brand is right, "সেটিংস খুলুন" lands on the autostart / background screen (or the closest one), "অনুমতি দিন" shows Android's battery dialog and the pill turns "অনুমতি আছে"; on duty with the service killed from the brand's task manager, Today shows the red line within a minute; off duty nothing shows
- [ ] Home (2026-11-26) on a 360 dp phone at font scale 1.3 in bn and en, light and dark: nothing cut or overlapping; KPI tiles scroll to their section
- [ ] Home v3 (2026-12-09, FR-M-106) on a 360 × 800 phone: six shortcuts visible without scrolling; each work count (promised, due, overdue, broken) and "N more" land on their section header under the filter chips; Collected / Attendance tabs open and close, times never wrap at 1.0 and stay readable at 1.3; "জমা" opens the Deposit screen and a deposit from it works offline
- [ ] Promises (FR-M-086, against a 1.54.0 server): the Promise button's badge, Home's "ভাঙা promise" line, the filter chip and the ভাঙা tab show the same number; save a promise for a broken customer in airplane mode → they leave the list at once and stay out after sync; a customer broken last month is still listed this month; the customer's "সব দেখুন" history loads online and shows the phone's promises offline with the banner
- [ ] Pull to refresh (FR-M-079) on each screen in the audit: works on an empty list too; forms have none
- [ ] Bangla renders correctly everywhere (conjuncts ক্ষ ঙ্গ ন্ত্র, reph, ya-phala, hasanta), no clipped matras at font scale 1.3
**Offline & sync**
- [ ] Airplane mode full day simulation (20 actions), then sync on 2G/EDGE (developer network throttling or real SIM)
- [ ] Network flaps during upload; no duplicates (verify in admin)
- [ ] App force-stopped and phone rebooted with queue → queue intact
- [ ] Places (FR-M-063): long-press the map in airplane mode, add a place, edit it, ask to move a colleague's place; back online they reach the admin panel once each; labels readable on a 5" phone at 130 % text
- [ ] Photos (FR-M-069): take an attendance selfie and a visit photo against the live server (cloudinary); each leaves the sync centre's photo list within a minute online; in airplane mode the list says "no connection" with a next try time, and Retry uploads it once back online
- [ ] Super admin (FR-M-070): log in as a super admin on a 1.45.0 server: no duty card, no attendance tile, no attendance card in Me, no location notification
- [ ] Possible customers (FR-M-073): add one in airplane mode off duty (location switch disabled), one on duty with location; change one before it is sent; back online both reach the admin panel once with the changed words
- [ ] Storage nearly full → photo capture shows clear error, data still saved
**Money**
- [ ] Collection flow ≤ 15 s for experienced user; amount in words correct for 1, 15, 101, 1,000, 1,00,000, 12,50,500
- [ ] Receipt image shares to WhatsApp and is readable
- [ ] Cash limit warn/block per setting works offline
- [ ] Same-day warning (0.10.0): collect twice on one installment invoice in a day; the second shows the warning, is still saved and synced, and arrives in admin as a conflict (OD-27 default)
- [ ] Real ERP data (0.10.0, against field-api in `live` mode): invoice numbers, products and serials, late fees and the ERP receipt numbers match the ERP for 5 customers; returned invoices are not offered for collection
**Camera & media**
- [ ] No gallery option anywhere; watermark correct; size ≤ 250 KB; upload resumes after network loss
**Location (P2)**
- [ ] 9 h duty test (bike + walk) battery ≤ 12 %; persistent notification visible; no points after work-out; tracking resumes after reboot while on duty
- [ ] OEM killing: lock screen for 1 h on Xiaomi/Oppo/Vivo; heartbeat gaps visible in admin if killed
- [ ] Mock GPS app → flagged
- [ ] Attendance photo: front camera opens at work-in, break start, break end, work-out; cancelling records nothing; offline the duty status changes at once and the events reach admin in order with photos after reconnecting
- [ ] Co-work with two phones on staging: A asks B; B sees the invitation after a pull and accepts; both see the group; A records a visit offline with the co-work switch on; after reconnecting B sees it on the customer timeline as "recorded by A", admin shows it as one joint visit with both; B's work-out removes B from A's group
- [ ] Targets on staging: set a personal target in admin → Today shows it after a pull; mark a holiday → "day off"; My performance matches the admin staff report for the month; leaderboard appears only after the admin turns it on
- [ ] Map pin on a real phone (0.8.0): the map pans and pinches smoothly under the fixed pin; the my-location button brings it to the phone; a location shared on WhatsApp pasted in "type coordinates" lands on the right house; for a customer without a location "Set pin" works offline and the pin shows on the map after reconnecting; moving an existing pin shows "waiting for manager approval" and arrives in admin pin approvals with the phone distance; with a photo the proposal arrives after the photo uploads
- [ ] Notices, leave and guarantor (0.9.0) on staging: a notice sent from admin with "must read" shows on Today after a pull; tapping "পড়েছি" in airplane mode shows "will be sent", and after reconnecting the admin recipients list shows the tap time; asking for leave offline says the network is needed; a request approved or rejected in admin shows its reason after reopening Leave; the guarantor call button opens the phone dialer with the guarantor's number and the call shows on the customer timeline as a guarantor call
- [ ] Notification shows on work-in and disappears on work-out; Me tab card says "On · standard"
- [ ] Duty notification content (FR-M-132), Xiaomi + Samsung + Pixel: work in → the notification sits in the status bar (not under "Silent"), with no sound. It reads "ডিউটি শুরু 9:12 AM" and "GPS চালু (±8 মি.) · শেষ পাঠানো …". Go indoors → "GPS দুর্বল" within about 10 min. Airplane mode, save a visit → "1টি পাঠানোর অপেক্ষায়"; back online → the count goes and "শেষ পাঠানো" moves. Switch language to English → the next update is in English. Work out → gone.
- [ ] Notifications turned off (FR-M-132): on duty, turn off the app's notifications (or the "Duty status" channel) → Today shows "ডিউটির নোটিফিকেশন বন্ধ…"; a tap opens the app's notification settings; turn them on → the line goes within a minute.
- [ ] Admin sets `location.trackingProvider = paid` on this build → Me tab shows the fallback note, heartbeat reports it; tracking continues
- [ ] Visit suggestion appears after 5 min at a customer pin; "Not now" hides it for that customer
- [ ] Android 14+: foreground service type `location` accepted (no crash at work-in)
**Tasks & exit (0.12.0)**
- [ ] Back at Today / Customers / Map / Me asks "অ্যাপ বন্ধ করবেন?"; "থাকুন" stays, "অ্যাপ বন্ধ করুন" leaves; back from a customer or task page goes one step back with no question; Android 13+ predictive-back gesture behaves the same
- [ ] Admin gives a task: it shows on Today and Me → আমার কাজ after the next sync; "কাজ হয়েছে" in flight mode says "will be sent", goes out when online, and the admin sees the request; sent back with a reason shows the reason
**Tracking that does not stop silently (2026-11-30, FR-M-090, contract 1.58.0)**
- [ ] Location permission "While using the app": the gate blocks with steps 1 ✓, 2, 3; "Allow all the time" opens the app's permission screen (Android 11+), choosing it and coming back opens the app by itself
- [ ] Android 12+, location allowed as "Approximate" (FR-M-144): off duty the app opens; after work-in the gate shows "সঠিক লোকেশন (Precise) চালু করুন"; the button shows Android's "Precise" dialog (first time) or the app's settings; after switching on "Use precise location" and coming back the gate opens by itself; the office tracking day shows a permission change with `precise: false` then `true`.
- [ ] Home v3.1 (FR-M-145..147): collect from a due customer → it leaves "আজ দেয়" and the count drops; "হয়ে গেছে (1)" opens with one tap and its Collect still works; the day line moves; the Collected panel shows posted and pending apart; before work-in no "পরের গ্রাহক" card, after work-in the nearest open customer with Navigate opening Google Maps.
- [ ] On duty, app closed: switch GPS off → within seconds a loud "GPS বন্ধ — এখনই চালু করুন" alert; it sounds again after 3 min; a tap opens the one-tap "turn on location" box; OK → alert gone, admin's tracking status shows gps_on, the GPS-off gap ends
- [ ] Phone without Google Play services (Huawei): the alert's tap opens the location settings screen instead
- [ ] On duty, phone lying still for 20 min with the app closed: points keep arriving about every 5 min (no `tracking_lost` incident)
- [ ] On duty: force-stop the app from Settings, open it again → admin sees `app_killed_detected`; reboot the phone → `boot` and `service_started` (reason boot) without opening the app
- [ ] On duty: turn battery saver on and off → `battery_saver_on` / `_off` at the office; a mock-location app → `mock_detected` once
- [ ] Off duty: switch GPS off and on, reboot → nothing is sent and no alert sounds (§2.6)
- [ ] GPS off: Visit / Collect / Promise / new Possible customer (on duty) say "GPS বন্ধ …" with "GPS চালু করুন" and save nothing; after turning it on, saving works; with the office setting off they save and the office sees `no_location`
- [ ] Wake push (FR-M-091): a `tracking.wake` with the app killed restarts the service (duty notification back, `service_started` reason wake at the office) and the incident closes with the next point; off duty the same push does nothing
- [ ] Push token (FR-M-091): after sign-in the office sees the device's push token; after sign-out a test push to the old token fails and the server drops it
- [ ] Push in front / background / killed: a `sync` push (ERP edit of an assigned customer) updates the customer within about 15 s with the app open or in the background; a `tracking.alert` and a promise reminder show on "লোকেশন সতর্কতা" / "প্রতিশ্রুতির রিমাইন্ডার"; a notice without a channel shows on "বার্তা ও নোটিশ"
- [ ] Android 13+: POST_NOTIFICATIONS denied in onboarding → no pushes shown, app works; allowed later in Settings → pushes show

**Usability & accessibility**
- [ ] Sunlight readability outdoors (high-contrast mode on/off)
- [ ] TalkBack reads Bangla labels and amounts in words
- [ ] All targets ≥ 48 dp (Layout inspector spot-check)
- [ ] One-handed use: Collect, Visit, Promise reachable by thumb on 6.5" device
**Bad tags, Home v2 and Settings (2026-11-26, FR-M-081 to FR-M-084)**
- [ ] Outdoors in sunlight, light and dark mode: the seven tag frames and chips can be told apart, and পলাতক reads as the strongest
- [ ] A tag set on this phone shows its colour at once, also in flight mode; after the next sync it is still the same colour
- [ ] Home on a 360 dp phone: the filter chips scroll sideways with the thumb, stay under the top bar while the list scrolls, and the picked chip is always in sight; each count equals its section and the summary card
- [ ] Overdue filter with 300+ customers scrolls without a stutter on a 2 GB phone; flight mode changes nothing
- [ ] Branch manager login: Home lists the whole branch; the branch switcher narrows it; field staff see only their own and unassigned
- [ ] Quick-action grid: nine equal cells, each opens its screen and Back returns to Home; badges follow unread notices and open tasks; TalkBack reads "নোটিশ: ২টি অপেক্ষায়"
- [ ] Settings: every row opens what it says; language, digits, theme and high contrast apply at once; sign-out is refused while anything is unsent
**Security**
- [ ] App lock after 5 min background; PIN lockout after 5 tries
- [ ] Screenshots blocked on money screens when setting on
- [ ] Rooted/emulator device reported to admin

## 4. Performance budgets
Cold start ≤ 3 s (Redmi 2 GB); customer list of 2,000 scrolls without dropped frames > 5 % (DevTools); Today screen first frame ≤ 500 ms after unlock; APK ≤ 30 MB per ABI; memory ≤ 250 MB.

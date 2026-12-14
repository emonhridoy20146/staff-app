# 10 — Glossary (Bangla UI words)

One word per idea in the Bangla UI (FR-M-152, UX audit item 8, 2026-12-14). `dart run tool/check_l10n.dart` (CI)
and `test/tool/l10n_glossary_test.dart` fail on any English word in `app_bn.arb` that is not listed in
`tool/l10n_glossary.dart`. Adding a word there is a decision: write it here with its reason.

## Bangla words to use

| Idea | Use | Not |
|---|---|---|
| Customer (in sentences) | গ্রাহক | customer, কাস্টমার |
| Collection (money taken) | আদায় | কালেকশন |
| Deposit | জমা | ডিপোজিট |
| Receipt | রসিদ | রিসিট |
| Problem (sync) | সমস্যা | এরর |
| Waiting (not sent yet) | অপেক্ষমাণ / ফোনে N | পেন্ডিং |
| Times of day | সকাল / দুপুর / বিকেল / সন্ধ্যা / রাত + 12-hour clock (FR-M-150) | AM / PM |

## English that stays (names, codes)

ERP, GPS, PIN, MB, HR, ID, OK, English (the language choice), OpenStreetMap (attribution), Nagad, Precise and
Allow (the phone's own words the staff must find on screen), `XXXXXXXXX` (phone-number shape), demo (the demo
login), admin-web and `attendance.override` (the office app and a permission key, quoted as they are).

The battery and background guides (`oemGuide*`) quote each phone's English settings exactly, so they are exempt.

## The owner's own words (not changed by the app team)

| Word | Where | Source |
|---|---|---|
| Promise / promise | The Promise screen, its shortcut and the promise marks | owner request FR-M-086 (2026-11-30) |
| customer | "ফেরত পণ্যের customer" marker | owner request FR-M-085 (2026-11-26) |
| late, duty, overtime, weekly off, off-day, target, employee, office, rate, net, gross, performance bonus | HR screens and attendance late lines | HR wording **waits for the owner's decision** (coordinator, 2026-12-13); unchanged until then |

Open questions for the owner (nothing is changed until they choose):
- Counts and sentences say "প্রতিশ্রুতি" (52 strings) while the Promise screen and its marks say "promise"
  (17 strings).
- Attendance is "হাজিরা" in 33 strings (giving attendance, HR) and "উপস্থিতি" on the attendance screen's title, its
  button and the leaderboard note.

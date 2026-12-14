import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/format/dates.dart';
import 'package:staff_app/core/format/digits.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';

/// FR-M-150 (UX audit item 9): a time in Bangla says the part of the day first (`সকাল ৯:০৮`), never "AM/PM";
/// English keeps `9:08 AM`. Dhaka time (UTC+6), whatever the phone's zone.
void main() {
  DateTime dhaka(int h, int m) => DateTime.utc(2026, 12, 14, h, m).subtract(const Duration(hours: 6));

  test('the part of the day at every boundary', () {
    expect([for (final h in [0, 4, 5, 11, 12, 14, 15, 17, 18, 19, 20, 23]) bnDayPart(h)],
        ['রাত', 'রাত', 'সকাল', 'সকাল', 'দুপুর', 'দুপুর', 'বিকেল', 'বিকেল', 'সন্ধ্যা', 'সন্ধ্যা', 'রাত', 'রাত']);
  });

  test('Bangla: part of the day first, 12-hour clock, the chosen digits; English unchanged', () {
    expect(formatTimeDhaka(dhaka(9, 8), DigitStyle.bangla, lang: 'bn'), 'সকাল ৯:০৮');
    expect(formatTimeDhaka(dhaka(13, 15), DigitStyle.bangla, lang: 'bn'), 'দুপুর ১:১৫');
    expect(formatTimeDhaka(dhaka(0, 5), DigitStyle.bangla, lang: 'bn'), 'রাত ১২:০৫');
    expect(formatTimeDhaka(dhaka(18, 45), DigitStyle.latin, lang: 'bn'), 'সন্ধ্যা 6:45', reason: 'Bangla words with Latin digits when the user picked them');
    expect(formatTimeDhaka(dhaka(9, 8), DigitStyle.latin), '9:08 AM');
    expect(formatTimeDhaka(dhaka(21, 0), DigitStyle.latin, lang: 'en'), '9:00 PM');
  });

  test('Fmt: time and date-time in the user\'s language', () {
    const bn = Fmt('bn', DigitStyle.bangla);
    const en = Fmt('en', DigitStyle.latin);
    expect(bn.time(dhaka(16, 30)), 'বিকেল ৪:৩০');
    expect(bn.dateTime(dhaka(10, 42)), '১৪ ডিসেম্বর, সকাল ১০:৪২');
    expect(en.dateTime(dhaka(10, 42)), '14 Dec, 10:42 AM');
    // Dhaka midnight: 23:59 is still the 14th at night, 00:00 is the 15th.
    expect(bn.dateTime(dhaka(23, 59)), '১৪ ডিসেম্বর, রাত ১১:৫৯');
    expect(bn.dateTime(dhaka(24, 0)), '১৫ ডিসেম্বর, রাত ১২:০০');
  });
}

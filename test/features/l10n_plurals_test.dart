import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/l10n/app_localizations_en.dart';

/// UX audit 2026-12-13: English counts said "1 problems". The counted strings pick the singular for one.
void main() {
  final l = AppLocalizationsEn();
  test('one is singular, more is plural', () {
    expect(l.syncProblems('1'), '1 problem');
    expect(l.syncProblems('3'), '3 problems');
    expect(l.todayProblemsBanner('1'), '1 problem needs your attention');
    expect(l.customersCount('1'), '1 customer');
    expect(l.customersCount('24'), '24 customers');
    expect(l.leaveDays('1'), '1 day');
    expect(l.erpAgeDays('2'), '2 days ago');
    expect(l.logoutBlocked('1'), startsWith('1 item is not'));
  });
}

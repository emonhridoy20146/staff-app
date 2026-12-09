import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/format/digits.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/theme/app_theme.dart';
import 'package:staff_app/features/customers/src/data/customer_repository.dart';
import 'package:staff_app/features/customers/src/presentation/invoice_summary.dart';
import 'package:staff_app/l10n/app_localizations.dart';

/// FR-M-103 (owner request 2026-12-09): the invoice card shows invoice date, expiry, the next installment
/// and the missed ones without opening it. Fake data only.
void main() {
  PlanRow plan({String kind = 'installment', String? saleDate = '2026-01-05', String status = 'active', int outstanding = 1000000}) => PlanRow(
        erpPlanId: 'p1',
        customerId: 'c1',
        product: 'Fridge',
        startDate: '2026-02-05',
        finalDueDate: '2027-01-05',
        installmentCount: 4,
        totalPayablePoisha: 2000000,
        downPaymentPoisha: 0,
        paidPoisha: 1000000,
        outstandingPoisha: outstanding,
        status: status,
        badSuggested: false,
        kind: kind,
        invoiceNo: 'INV-1',
        saleDate: saleDate,
        writtenOffPoisha: 0,
      );

  ScheduleLineRow line(int seq, String due, String status, {int paid = 0}) => ScheduleLineRow(
        erpPlanId: 'p1',
        seq: seq,
        dueDate: due,
        amountPoisha: 500000,
        paidPoisha: paid,
        status: status,
        estimated: false,
        lateFeePoisha: 0,
        rolled: false,
        daysLate: 0,
        missed: status == 'overdue',
      );

  final lines = [
    line(1, '2026-10-05', 'overdue', paid: 200000), // 3,000 left
    line(2, '2026-11-05', 'overdue'), // 5,000 left
    line(3, '2026-12-05', 'paid', paid: 500000),
    line(4, '2027-01-05', 'upcoming'),
  ];

  Future<void> show(WidgetTester tester, PlanWithSchedule p, String lang, {String today = '2026-12-09'}) async {
    final fmt = Fmt(lang, lang == 'bn' ? DigitStyle.bangla : DigitStyle.latin);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fmtProvider.overrideWithValue(fmt)],
        child: MaterialApp(
          locale: Locale(lang),
          theme: AppTheme.light(),
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: InvoiceSummary(plan: p, today: today)),
        ),
      ),
    );
  }

  String text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

  testWidgets('English: dates, next installment, missed with count and amount', (tester) async {
    await show(tester, PlanWithSchedule(plan(), lines), 'en');
    expect(text(tester, 'plan-dates-p1'), 'Invoice 5 Jan 2026 · Expires 5 Jan 2027');
    expect(text(tester, 'plan-next-p1'), '3 remaining · Next installment 5 Jan 2027 · ${const Fmt('en', DigitStyle.latin).money(500000)}');
    expect(text(tester, 'plan-missed-p1'), 'Missed 2 · ${const Fmt('en', DigitStyle.latin).money(800000)}');
  });

  testWidgets('Bangla: the same lines in Bangla digits', (tester) async {
    await show(tester, PlanWithSchedule(plan(), lines), 'bn');
    expect(text(tester, 'plan-dates-p1'), startsWith('ইনভয়েস ৫ জানুয়ারি ২০২৬ · মেয়াদ শেষ ৫ জানুয়ারি ২০২৭'));
    expect(text(tester, 'plan-next-p1'), contains('পরের কিস্তি ৫ জানুয়ারি ২০২৭'));
    expect(text(tester, 'plan-missed-p1'), startsWith('মিস ২টি · '));
  });

  testWidgets('invoice date falls back to the first installment date; no missed line when none is missed', (tester) async {
    await show(tester, PlanWithSchedule(plan(saleDate: null), [line(1, '2027-01-05', 'upcoming')]), 'en');
    expect(text(tester, 'plan-dates-p1'), startsWith('Invoice 5 Feb 2026'));
    expect(find.byKey(const Key('plan-missed-p1')), findsNothing);
  });

  testWidgets('cash sale: invoice date only; credit sale: pay-by date, no next installment; returned: dates only', (tester) async {
    await show(tester, PlanWithSchedule(plan(kind: 'cash', status: 'closed'), const []), 'en');
    expect(text(tester, 'plan-dates-p1'), 'Invoice 5 Jan 2026');
    expect(find.byKey(const Key('plan-next-p1')), findsNothing);

    await show(tester, PlanWithSchedule(plan(kind: 'credit'), [line(1, '2027-01-05', 'upcoming')]), 'en');
    expect(text(tester, 'plan-dates-p1'), 'Invoice 5 Jan 2026 · Pay by 5 Jan 2027');
    expect(find.byKey(const Key('plan-next-p1')), findsNothing);

    await show(tester, PlanWithSchedule(plan(status: 'closed'), lines), 'en');
    expect(text(tester, 'plan-dates-p1'), contains('Expires'));
    expect(find.byKey(const Key('plan-next-p1')), findsNothing);
    expect(find.byKey(const Key('plan-missed-p1')), findsNothing);
  });

  testWidgets('Dhaka midnight: a line due on the 9th turns missed once the business date is the 10th', (tester) async {
    final p = PlanWithSchedule(plan(), [line(1, '2026-12-09', 'due'), line(2, '2027-01-09', 'upcoming')]);
    await show(tester, p, 'en', today: '2026-12-09');
    expect(find.byKey(const Key('plan-missed-p1')), findsNothing);
    await show(tester, p, 'en', today: '2026-12-10');
    expect(text(tester, 'plan-missed-p1'), startsWith('Missed 1 · '));
  });
}

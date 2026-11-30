@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../flows/helpers.dart';
import 'shot_helpers.dart';

/// Promise cycles (FR-M-086, contract 1.54.0): the Promise screen's broken tab (newest break first, days since,
/// ×N, who, paid of promised), the customer page's Promise history section, the full history and the Home grid
/// with the Promise button and its badge. Regenerate: `flutter test --tags screenshots --update-goldens`.
///
/// The demo data: c-1013 broke two promises, c-1017 kept part of the latest one. The fake server also holds two
/// older promises of c-1013 for the history.
Future<void> seedHistory(Harness h) async {
  h.api.addServerPromise({
    'id': 'srv-p1', 'customerId': 'c-1013', 'status': 'broken', 'createdDate': '2026-11-03', 'promisedDate': '2026-11-06', 'promisedAmountPoisha': 150000,
    'paidTowardsPoisha': 0, 'createdByName': 'রাকিব হাসান', 'attempt': 2, 'followUpOf': 'srv-p0', 'createdAt': '2026-11-03T05:00:00.000Z', 'note': 'ধান কাটার পরে',
  });
  h.api.addServerPromise({
    'id': 'srv-p0', 'customerId': 'c-1013', 'status': 'broken', 'createdDate': '2026-10-20', 'promisedDate': '2026-10-25', 'promisedAmountPoisha': 200000,
    'paidTowardsPoisha': 0, 'createdByName': 'সজীব আহমেদ', 'attempt': 1, 'createdAt': '2026-10-20T05:00:00.000Z',
  });
  h.api.addServerPromise({
    'id': 'srv-k1', 'customerId': 'c-1013', 'status': 'kept', 'createdDate': '2026-09-02', 'promisedDate': '2026-09-05', 'promisedAmountPoisha': 120000,
    'paidTowardsPoisha': 120000, 'createdByName': 'রাকিব হাসান', 'attempt': 1, 'createdAt': '2026-09-02T05:00:00.000Z',
  });
}

void main() {
  setUpAll(loadShotFonts);

  const phone = Size(412, 892);

  Future<void> screen(WidgetTester t, String name, {bool dark = false, String lang = 'bn', double textScale = 1.0}) async {
    final h = await readyShot(t, size: phone, dark: dark, lang: lang, textScale: textScale);
    await takeShot(t, h, name, go: '/promises');
  }

  Future<void> page(WidgetTester t, String name, {bool dark = false, String lang = 'bn'}) async {
    final h = await readyShot(t, size: const Size(412, 1400), dark: dark, lang: lang, setup: seedHistory);
    await takeShot(t, h, name, go: '/customers/c-1013', then: () async {
      final section = find.byKey(const Key('promise-history-section'), skipOffstage: false);
      await t.scrollUntilVisible(section, 300, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(t.element(section));
    });
  }

  Future<void> history(WidgetTester t, String name, {bool dark = false, String lang = 'bn'}) async {
    final h = await readyShot(t, size: phone, dark: dark, lang: lang, setup: seedHistory);
    await takeShot(t, h, name, go: '/promises/history/c-1013');
  }

  testWidgets('promise screen bn light', (t) => screen(t, 'promises/screen-bn-light'));
  testWidgets('promise screen bn dark', (t) => screen(t, 'promises/screen-bn-dark', dark: true));
  testWidgets('promise screen en light', (t) => screen(t, 'promises/screen-en-light', lang: 'en'));
  testWidgets('promise screen en dark', (t) => screen(t, 'promises/screen-en-dark', lang: 'en', dark: true));
  testWidgets('promise screen bn light, text 1.3', (t) => screen(t, 'promises/screen-bn-light-scale130', textScale: 1.3));
  testWidgets('customer page promise history bn light', (t) => page(t, 'promises/customer-page-bn-light'));
  testWidgets('customer page promise history bn dark', (t) => page(t, 'promises/customer-page-bn-dark', dark: true));
  testWidgets('customer page promise history en light', (t) => page(t, 'promises/customer-page-en-light', lang: 'en'));
  testWidgets('customer page promise history en dark', (t) => page(t, 'promises/customer-page-en-dark', lang: 'en', dark: true));
  testWidgets('full promise history bn light', (t) => history(t, 'promises/history-bn-light'));
  testWidgets('full promise history en dark', (t) => history(t, 'promises/history-en-dark', lang: 'en', dark: true));
  testWidgets('home grid with the Promise button bn light, text 1.3', (t) async {
    final h = await readyShot(t, size: const Size(412, 1400), textScale: 1.3);
    await takeShot(t, h, 'promises/home-bn-light-scale130', go: '/today');
  });
}

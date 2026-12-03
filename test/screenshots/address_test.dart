@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/providers.dart';

import '../flows/helpers.dart';
import 'shot_helpers.dart';

/// Customer secondary address (FR-M-101, contract 1.65.0): the customer page with the ERP and the second address,
/// an open request under it, the add sheet, the history and Admin → Approvals with an address request.
/// Regenerate: `flutter test --tags screenshots --update-goldens test/screenshots/address_test.dart`.
Future<void> seedAddress(Harness h) async {
  h.api.setSecondaryAddress('c-1002', 'স্কুলের পেছনে, লাল গেটের বাড়ি');
  h.api.requestSecondaryAddress('c-1002', text: 'নতুন বাজার রোড, রেল গেটের পাশে', reason: 'গ্রাহক বাসা বদলেছেন');
  await h.read(syncEngineProvider).syncNow();
}

void main() {
  setUpAll(loadShotFonts);

  const phone = Size(412, 892);

  Future<void> page(WidgetTester t, String name, {bool dark = false, String lang = 'bn', double textScale = 1.0}) async {
    final h = await readyShot(t, size: phone, dark: dark, lang: lang, textScale: textScale, setup: seedAddress);
    await takeShot(t, h, name, go: '/customers/c-1002', then: () async {
      final block = find.byKey(const Key('detail-address'), skipOffstage: false);
      await t.scrollUntilVisible(block, 200, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(t.element(block), alignment: 0.15);
      await t.pump(const Duration(milliseconds: 300));
    });
  }

  Future<void> sheet(WidgetTester t, String name, {bool dark = false, String lang = 'bn'}) async {
    final h = await readyShot(t, size: phone, dark: dark, lang: lang);
    await takeShot(t, h, name, go: '/customers/c-1001', then: () async {
      final add = find.byKey(const Key('address-add'), skipOffstage: false);
      await t.scrollUntilVisible(add, 200, scrollable: find.byType(Scrollable).first);
      await t.tap(add);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    });
  }

  testWidgets('customer page with both addresses bn light', (t) => page(t, 'address/page-bn-light'));
  testWidgets('customer page with both addresses bn dark', (t) => page(t, 'address/page-bn-dark', dark: true));
  testWidgets('customer page with both addresses en light', (t) => page(t, 'address/page-en-light', lang: 'en'));
  testWidgets('customer page with both addresses en dark', (t) => page(t, 'address/page-en-dark', lang: 'en', dark: true));
  testWidgets('customer page with both addresses bn light, text 1.3', (t) => page(t, 'address/page-bn-light-scale130', textScale: 1.3));
  testWidgets('add sheet bn light', (t) => sheet(t, 'address/add-sheet-bn-light'));
  testWidgets('add sheet en dark', (t) => sheet(t, 'address/add-sheet-en-dark', lang: 'en', dark: true));
  testWidgets('history bn light', (t) async {
    final h = await readyShot(t, size: phone, setup: seedAddress);
    await takeShot(t, h, 'address/history-bn-light', go: '/customers/c-1002/address-history');
  });
  testWidgets('approvals with an address request bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1400), setup: (h) async {
      h.api.admin.enabled = true;
      await seedAddress(h);
    });
    await takeShot(t, h, 'address/approvals-bn-light', go: '/admin/approvals');
  });
}

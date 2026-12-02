import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/ui/brand.dart';
import 'package:staff_app/l10n/app_localizations.dart';

/// The brand wordmark replaces the "হ" monogram (owner 2026-12-02): the full company name, never overflowing at
/// 320 dp and font scale 1.3, in both languages.
void main() {
  for (final lang in ['bn', 'en']) {
    for (final size in [36.0, 56.0, 88.0]) {
      testWidgets('$lang, size $size: the whole name fits at 320 dp and text 1.3', (t) async {
        t.view.physicalSize = const Size(320, 600);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
          home: Scaffold(body: Padding(padding: const EdgeInsets.all(24), child: Center(child: BrandMark(size: size)))),
        ));
        final name = lang == 'bn' ? 'হাওলাদার ইলেকট্রনিক্স' : 'Howlader Electronics';
        expect(find.text(name), findsOneWidget);
        expect(find.text('হ'), findsNothing);
        expect(t.takeException(), isNull);
        expect(t.getSize(find.byKey(const Key('brand-wordmark'))).width, lessThanOrEqualTo(320 - 48));
        expect(find.bySemanticsLabel(name), findsOneWidget);
      });
    }
  }
}

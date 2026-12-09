@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shot_helpers.dart';

/// Home (Today) in every look the owner reviews (2026-11-26 redesign):
/// bn / en, light / dark, a 360 dp phone, 1.3 text scale, the whole page and
/// the empty day. Regenerate: `flutter test --tags screenshots --update-goldens`.
void main() {
  setUpAll(loadShotFonts);

  const tall = Size(412, 2000);
  const small = Size(360, 780);
  const smallTall = Size(360, 2000);

  testWidgets('home bn light', (t) async => takeShot(t, await readyShot(t), 'home/home-bn-light', go: '/today'));
  testWidgets('home bn dark', (t) async => takeShot(t, await readyShot(t, dark: true), 'home/home-bn-dark', go: '/today'));
  testWidgets('home en light', (t) async => takeShot(t, await readyShot(t, lang: 'en'), 'home/home-en-light', go: '/today'));
  testWidgets('home en dark', (t) async => takeShot(t, await readyShot(t, lang: 'en', dark: true), 'home/home-en-dark', go: '/today'));
  testWidgets('home bn full page', (t) async => takeShot(t, await readyShot(t, size: tall), 'home/home-bn-full', go: '/today'));
  testWidgets('home en dark full page', (t) async => takeShot(t, await readyShot(t, size: tall, lang: 'en', dark: true), 'home/home-en-dark-full', go: '/today'));
  testWidgets('home 360dp', (t) async => takeShot(t, await readyShot(t, size: small), 'home/home-bn-360', go: '/today'));
  testWidgets('home 360dp text 1.3 full', (t) async => takeShot(t, await readyShot(t, size: smallTall, textScale: 1.3), 'home/home-bn-360-scale130-full', go: '/today'));
  testWidgets('home en 360dp text 1.3', (t) async => takeShot(t, await readyShot(t, size: small, textScale: 1.3, lang: 'en'), 'home/home-en-360-scale130', go: '/today'));
  testWidgets('home before work-in, nothing collected', (t) async => takeShot(t, await readyShot(t, workIn: false, collect: false), 'home/home-bn-start-of-day', go: '/today'));
  // Owner request 2026-12-09: the Collected today and Attendance tabs, each opened (bn light 1.3 at 360 dp, en dark).
  Future<void> open(WidgetTester t, String tab) async => t.tap(find.byKey(Key(tab)));
  testWidgets('home collected open 360dp 1.3', (t) async {
    final h = await readyShot(t, size: small, textScale: 1.3);
    await takeShot(t, h, 'home/home-bn-360-scale130-collected-open', go: '/today', then: () => open(t, 'overview-collected'));
  });
  testWidgets('home attendance open 360dp 1.3', (t) async {
    final h = await readyShot(t, size: small, textScale: 1.3);
    await takeShot(t, h, 'home/home-bn-360-scale130-attendance-open', go: '/today', then: () => open(t, 'overview-attendance'));
  });
  testWidgets('home en dark collected open', (t) async {
    final h = await readyShot(t, lang: 'en', dark: true, size: small);
    await takeShot(t, h, 'home/home-en-dark-collected-open', go: '/today', then: () => open(t, 'overview-collected'));
  });
  testWidgets('home en dark attendance open', (t) async {
    final h = await readyShot(t, lang: 'en', dark: true, size: small);
    await takeShot(t, h, 'home/home-en-dark-attendance-open', go: '/today', then: () => open(t, 'overview-attendance'));
  });
  testWidgets('deposit screen bn', (t) async => takeShot(t, await readyShot(t, size: small), 'home/deposit-bn-light', go: '/cash/deposit'));
  testWidgets('deposit screen en dark 1.3', (t) async => takeShot(t, await readyShot(t, size: small, lang: 'en', dark: true, textScale: 1.3), 'home/deposit-en-dark-scale130', go: '/cash/deposit'));
}

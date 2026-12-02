import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/auth/auth.dart';

import 'helpers.dart';

/// Owner 2026-12-02: the company name shows once per screen (the wordmark); the titles say what the screen is for.
void main() {
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('login: the name once (wordmark), title "লগইন করুন"', (t) async {
    final h = Harness();
    await t.runAsync(() async {
      await h.read(uiPrefsProvider.notifier).update(const UiPrefs(language: 'bn'));
      await h.read(sessionProvider.notifier).restore();
    });
    t.view.physicalSize = const Size(412, 1000) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('হাওলাদার ইলেকট্রনিক্স'), findsOneWidget);
    expect(find.text('লগইন করুন'), findsWidgets); // hero title (the button says the same)
    expect(find.text('ব্রাঞ্চ ম্যানেজারের দেওয়া ফোন নম্বর ও পাসওয়ার্ড দিন'), findsOneWidget, reason: 'the hint once, in the hero');

    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  testWidgets('PIN screen: the name once, with its own title', (t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 1000) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    h.read(sessionProvider.notifier).lock();
    await settle(t);
    expect(find.byType(PinScreen), findsOneWidget);
    expect(find.text('হাওলাদার ইলেকট্রনিক্স'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });
}

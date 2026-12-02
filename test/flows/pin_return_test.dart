import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/auth/auth.dart';

import 'helpers.dart';

/// FR-M-097: "PIN ভুলে গেছেন?" opens the password login; from there the user can go back to the PIN, but only when
/// this phone has a PIN for a signed-in user. Lockouts and attempts are unchanged.
void main() {
  group('session', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.dispose();
    });

    test('from the PIN screen: back to the PIN with the attempts kept', () async {
      await h.signIn();
      final s = h.read(sessionProvider.notifier);
      s.lock();
      expect(await s.unlock('1111'), isFalse);
      s.usePassword();
      expect((h.read(sessionProvider).stage, h.read(sessionProvider).canReturnToPin), (SessionStage.signedOut, true));
      s.backToPin();
      expect((h.read(sessionProvider).stage, h.read(sessionProvider).pinFailures), (SessionStage.locked, 1));
      expect(h.read(sessionProvider).canReturnToPin, isFalse);
      expect(await s.unlock('2580'), isTrue);
    });

    test('no way back after 5 wrong PINs, after logout, or on a first login', () async {
      final s = h.read(sessionProvider.notifier);
      await s.restore();
      expect(h.read(sessionProvider).canReturnToPin, isFalse, reason: 'first login: no PIN yet');
      s.backToPin();
      expect(h.read(sessionProvider).stage, SessionStage.signedOut);

      await h.signIn();
      s.lock();
      for (var i = 0; i < 5; i++) {
        await s.unlock('1111');
      }
      expect(h.read(sessionProvider).lockedOut, isTrue);
      s.usePassword();
      expect(h.read(sessionProvider).canReturnToPin, isFalse, reason: 'locked out: password only');
      s.backToPin();
      expect(h.read(sessionProvider).stage, SessionStage.signedOut);
    });

    test('logout ends it', () async {
      await h.signIn();
      final s = h.read(sessionProvider.notifier);
      s.lock();
      s.usePassword();
      await h.read(syncEngineProvider).syncNow();
      await s.logout();
      expect(h.read(sessionProvider).canReturnToPin, isFalse);
      s.backToPin();
      expect(h.read(sessionProvider).stage, SessionStage.signedOut);
    });
  });

  group('screen', () {
    Future<void> settle(WidgetTester t, [int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('the link and Android back both return to the PIN; without a PIN there is no link', (t) async {
      final h = Harness();
      await t.runAsync(h.signIn);
      t.view.physicalSize = const Size(412, 1000) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      h.read(sessionProvider.notifier).lock();
      await settle(t);
      expect(find.byType(PinScreen), findsOneWidget);

      await t.tap(find.text('পিন ভুলে গেছেন? পাসওয়ার্ড দিয়ে লগইন'));
      await settle(t);
      expect(find.byType(LoginScreen), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('login-back-to-pin')));
      await t.tap(find.text('PIN দিয়ে লগইন করুন'));
      await settle(t);
      expect(find.byType(PinScreen), findsOneWidget);

      await t.tap(find.text('পিন ভুলে গেছেন? পাসওয়ার্ড দিয়ে লগইন'));
      await settle(t);
      expect(find.byType(LoginScreen), findsOneWidget);
      await t.binding.handlePopRoute(); // Android back
      await settle(t);
      expect(find.byType(PinScreen), findsOneWidget);

      // Locked out (5 wrong PINs): the password screen has no PIN link.
      final s = h.read(sessionProvider.notifier);
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => s.unlock('1111'));
      }
      await settle(t);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byKey(const Key('login-back-to-pin')), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    });
  });
}

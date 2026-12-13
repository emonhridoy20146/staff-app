import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/ui/common.dart';
import 'package:staff_app/features/auth/auth.dart';
import 'package:staff_app/features/auth/src/session_controller.dart' show LoginError, LoginFailure;
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/l10n/app_localizations.dart';

import 'helpers.dart';

/// FR-M-110 (field-api contract 1.79.0, ADR-082): the office deactivated the account or removed this phone.
/// The session ends at once (no new work can start) and NOTHING unsynced is deleted (CLAUDE.md §2.3).
CollectionInput cash(String customerId, int poisha) => CollectionInput(
      customerId: customerId,
      customerName: 'Test',
      customerCode: 'T-1',
      amountPoisha: poisha,
      method: PaymentMethod.cash,
    );

/// The session's clean-up after a refusal runs unawaited (from the network layer); let it finish.
Future<void> settleRevoke() => Future<void>.delayed(const Duration(milliseconds: 200));

void main() {
  for (final code in ['ACCOUNT_DISABLED', 'DEVICE_REVOKED']) {
    test('$code: signed out at the next call, the reason kept across a restart, the unsynced collection kept', () async {
      final h = Harness();
      await h.signIn();
      h.api.accessRevokedCode = code;
      final r = await h.read(recordCollectionProvider).call(cash('c-1001', 150000));
      await h.read(syncEngineProvider).kick();
      await settleRevoke();

      final s = h.read(sessionProvider);
      expect(s.stage, SessionStage.signedOut);
      expect(s.revokedCode, code);
      expect(h.read(tokenStoreProvider).hasSession, isFalse);
      expect(h.api.appliedPayloads.keys, isNot(contains(r.clientId)));

      // Never deleted: the collection and its outbox item stay for a re-activation.
      final db = h.read(databaseProvider);
      final row = await (db.select(db.collections)..where((t) => t.clientId.equals(r.clientId))).getSingle();
      expect(row.amountPoisha, 150000);
      final ob = await (db.select(db.outbox)..where((t) => t.mutationId.equals(r.clientId))).getSingle();
      expect(ob.state, 'pending');
      expect(await h.read(outboxReaderProvider).unsyncedCount(), greaterThan(0));

      // A restart still shows why (and stays signed out).
      await h.read(sessionProvider.notifier).restore();
      expect(h.read(sessionProvider).stage, SessionStage.signedOut);
      expect(h.read(sessionProvider).revokedCode, code);
      await h.dispose();
    });
  }

  test('the right password of a deactivated account says so; after re-activation the same user signs in and the queue is sent once', () async {
    final h = Harness();
    await h.signIn();
    h.api.accessRevokedCode = 'ACCOUNT_DISABLED';
    final r = await h.read(recordCollectionProvider).call(cash('c-1002', 50000));
    await h.read(syncEngineProvider).kick();
    await settleRevoke();
    expect(h.read(sessionProvider).revokedCode, 'ACCOUNT_DISABLED');

    await expectLater(
      h.read(sessionProvider.notifier).login('01712345678', 'newpass123'),
      throwsA(isA<LoginFailure>().having((f) => f.error, 'error', LoginError.accountDisabled)),
    );

    // The office turned it back on: same user, nothing wiped, the held collection goes up exactly once.
    h.api.accessRevokedCode = null;
    await h.read(sessionProvider.notifier).login('01712345678', 'newpass123');
    expect(h.read(sessionProvider).revokedCode, isNull);
    await h.read(syncEngineProvider).syncNow();
    expect(h.api.appliedPayloads.keys.where((k) => k == r.clientId), hasLength(1));
    expect(await h.read(secureStoreProvider).read('access_revoked'), isNull);
    await h.dispose();
  });

  test('a revoked refresh ends the session the same way', () async {
    final h = Harness();
    await h.signIn();
    h.api.accessRevokedCode = 'DEVICE_REVOKED';
    final t = await h.read(tokenStoreProvider).refreshAccessToken();
    expect(t, isNull);
    await settleRevoke();
    expect(h.read(sessionProvider).stage, SessionStage.signedOut);
    expect(h.read(sessionProvider).revokedCode, 'DEVICE_REVOKED');
    await h.dispose();
  });

  test('a refresh that gets no answer keeps the session; only a refused refresh ends it (FR-M-114)', () async {
    final h = Harness();
    await h.signIn();
    var expired = 0;
    final tokens = h.read(tokenStoreProvider);
    final before = tokens.onSessionExpired;
    tokens.onSessionExpired = () {
      expired++;
      before?.call();
    };
    h.api.offline = true;
    expect(await tokens.refreshAccessToken(), isNull);
    expect(expired, 0, reason: 'no network is not "session over"');
    expect(h.read(sessionProvider).stage, SessionStage.ready);
    expect(tokens.hasSession, isTrue);

    h.api.offline = false;
    expect(await tokens.refreshAccessToken(), isNotNull, reason: 'back online the same session goes on');
    expect(expired, 0);
    await h.dispose();
  });

  test('409 REFRESH_RACE: the refresh is tried once more; a second race keeps the session, never a sign-out', () async {
    final h = Harness();
    await h.signIn();
    final tokens = h.read(tokenStoreProvider);
    var expired = 0;
    final before = tokens.onSessionExpired;
    tokens.onSessionExpired = () {
      expired++;
      before?.call();
    };
    h.api.refreshRaces = 1;
    expect(await tokens.refreshAccessToken(), isNotNull, reason: 'the second try wins');
    h.api.refreshRaces = 2;
    expect(await tokens.refreshAccessToken(), isNull);
    expect(expired, 0);
    expect(h.read(sessionProvider).stage, SessionStage.ready);
    await h.dispose();
  });

  test('LoginFailure: 401 ACCOUNT_DISABLED is its own error with bn/en words', () {
    final bn = lookupAppLocalizations(const Locale('bn'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(bn.loginAccountDisabled, contains('অফিস আপনার অ্যাকাউন্ট বন্ধ করেছে'));
    expect(en.loginAccountDisabled, startsWith('Your account has been turned off by the office.'));
    expect(bn.loginDeviceRevoked, contains('এই ফোনটি আপনার অ্যাকাউন্ট থেকে সরিয়ে দিয়েছে'));
    expect(en.loginDeviceRevoked, startsWith('The office has removed this phone'));
  });

  for (final lang in ['bn', 'en']) {
    testWidgets(timeout: const Timeout(Duration(seconds: 60)), 'login screen ($lang) says why the session ended', (t) async {
      final h = Harness();
      t.view.physicalSize = const Size(412, 2400) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await h.signIn();
        await h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang));
        await h.read(sessionProvider.notifier).onAccessRevoked('DEVICE_REVOKED');
      });
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 100));
        }
      }

      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      await settle();
      final l = lookupAppLocalizations(Locale(lang));
      final banner = t.widget<InfoBanner>(find.byKey(const ValueKey('login-access-revoked')));
      expect(banner.text, l.loginDeviceRevoked);
      expect(banner.tone, BannerTone.danger);

      final db = h.read(databaseProvider);
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
      await t.runAsync(db.close);
    });
  }
}

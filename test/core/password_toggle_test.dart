import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/ui/amount_keypad.dart';
import 'package:staff_app/core/ui/password_field.dart';
import 'package:staff_app/l10n/app_localizations.dart';

/// FR-M-095: every password and PIN can be shown and hidden again, with TalkBack words.
void main() {
  Future<void> pump(WidgetTester t, Widget child) => t.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Center(child: child)),
        ),
      ));

  bool obscured(WidgetTester t) => t.widget<TextField>(find.byType(TextField)).obscureText;

  testWidgets('password: hidden first; the eye shows it and hides it again', (t) async {
    final c = TextEditingController(text: 'newpass123');
    addTearDown(c.dispose);
    await pump(t, PasswordField(controller: c, label: 'নতুন পাসওয়ার্ড'));
    expect(obscured(t), isTrue);
    expect(find.byTooltip('পাসওয়ার্ড দেখান'), findsOneWidget);
    await t.tap(find.byTooltip('পাসওয়ার্ড দেখান'));
    await t.pump();
    expect(obscured(t), isFalse);
    await t.tap(find.byTooltip('পাসওয়ার্ড লুকান'));
    await t.pump();
    expect(obscured(t), isTrue);
    expect(t.getSize(find.byType(IconButton)).height, greaterThanOrEqualTo(48));
  });

  testWidgets('PIN: dots until the eye; then the digits', (t) async {
    await pump(t, SingleChildScrollView(child: PinPad(length: 2, value: '25', onDigit: (_) {}, onBackspace: () {})));
    expect(find.byKey(const Key('pin-digit-0')), findsNothing);
    await t.tap(find.byTooltip('PIN দেখান'));
    await t.pump();
    expect(find.byKey(const Key('pin-digit-0')), findsOneWidget);
    expect(find.byKey(const Key('pin-digit-1')), findsOneWidget);
    await t.tap(find.byTooltip('PIN লুকান'));
    await t.pump();
    expect(find.byKey(const Key('pin-digit-0')), findsNothing);
  });

  testWidgets('a PIN pad without value has no eye', (t) async {
    await pump(t, SingleChildScrollView(child: PinPad(length: 2, onDigit: (_) {}, onBackspace: () {})));
    expect(find.byKey(const Key('pin-eye')), findsNothing);
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/ui/busy.dart';

/// FR-M-096: a wait is never silent.
void main() {
  testWidgets('runBlocking: a blocking spinner with words, then a tick, then it closes; back does nothing meanwhile', (t) async {
    final gate = Completer<bool>();
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold(body: Text('screen'));
    })));
    Future<bool>? run;
    run = runBlocking<bool>(ctx, message: 'হাজিরা দেওয়া হচ্ছে…', doneMessage: 'ফোনে সেভ হয়েছে', succeeded: (ok) => ok, task: () => gate.future);
    await t.pump();
    expect(find.byKey(const Key('blocking-busy')), findsOneWidget);
    expect(find.text('হাজিরা দেওয়া হচ্ছে…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await t.binding.handlePopRoute(); // Android back
    await t.pump();
    expect(find.byKey(const Key('blocking-busy')), findsOneWidget, reason: 'back cannot close it');

    gate.complete(true);
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('blocking-done')), findsOneWidget);
    expect(find.text('ফোনে সেভ হয়েছে'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 800));
    await t.pumpAndSettle();
    expect(await run, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('screen'), findsOneWidget);
  });

  testWidgets('runBlocking: a failed task closes without a tick; a throwing one closes too', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold(body: Text('screen'));
    })));
    final r = runBlocking<bool>(ctx, message: 'm', succeeded: (ok) => ok, task: () async => false);
    await t.pumpAndSettle();
    expect(await r, isFalse);
    expect(find.byType(AlertDialog), findsNothing);
    final thrown = runBlocking<bool>(ctx, message: 'm', task: () async => throw StateError('x'));
    await expectLater(thrown, throwsStateError);
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('BusyLabel: the label alone, or a spinner with it', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: FilledButton(onPressed: null, child: BusyLabel(busy: true, label: 'সেভ')))));
    expect(find.byKey(const Key('button-spinner')), findsOneWidget);
    expect(find.text('সেভ'), findsOneWidget);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: FilledButton(onPressed: null, child: BusyLabel(busy: false, label: 'সেভ')))));
    expect(find.byKey(const Key('button-spinner')), findsNothing);
  });
}

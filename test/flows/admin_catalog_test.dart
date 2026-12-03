import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/admin/src/admin_catalog_domain.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';

import 'helpers.dart';

/// Readable settings and audit (owner request 2026-12-03, contract 1.61.0): grouped settings with labels and values
/// in words, a search and a sheet; audit entries in words with actor · branch → target, group chips and a diff.
void main() {
  group('rules', () {
    Map<String, Object?> item(String key, String group, {String source = 'default', bool deprecated = false, String label = 'L'}) => {
          'key': key, 'group': group, 'label': {'bn': label, 'en': label}, 'help': {'bn': 'help', 'en': 'help'}, 'formatted': {'bn': '৳50,000', 'en': '৳50,000'},
          'defaultFormatted': {'bn': 'x', 'en': 'x'}, 'source': source, 'deprecated': deprecated,
        };

    test('sections follow the catalog order, unknown groups after, deprecated last, search on label/help/key', () {
      final v = SettingsCatalogView.fromJson({
        'branchId': null,
        'groups': [{'key': 'b', 'label': {'bn': 'বি', 'en': 'B'}}, {'key': 'a', 'label': {'bn': 'এ', 'en': 'A'}}],
        'items': [item('a.one', 'a'), item('b.old', 'b', deprecated: true), item('b.two', 'b', source: 'branch', label: 'Cash limit'), item('z.x', 'zz')],
      }, 'en');
      final s = v.sections('');
      expect(s.map((e) => e.$1.key), ['b', 'a', 'zz']);
      expect(s.first.$2.map((i) => i.key), ['b.two', 'b.old']);
      expect(s.first.$1.label, 'B');
      expect(v.sections('cash').single.$2.single.key, 'b.two');
      expect(v.sections('a.one').single.$1.key, 'a');
      expect(v.sections('nothing'), isEmpty);
      expect(v.items.firstWhere((i) => i.key == 'b.two').changed, isTrue);
      expect(v.items.firstWhere((i) => i.key == 'a.one').source, SettingSource.byDefault);
    });

    test('an audit entry in words; actor with branch code; target with code; diff changed first', () {
      final a = AuditItem.fromJson({
        'id': '1', 'action': 'settings.changed', 'label': {'bn': 'সেটিং বদলানো', 'en': 'Setting changed'}, 'group': 'settings',
        'actor': {'name': 'Admin', 'branchCode': 'HQ'}, 'target': {'type': 'user', 'id': 'u', 'name': {'en': 'Karim'}, 'code': 'FS014'},
        'summary': {'en': 'Setting changed: x'}, 'reason': ' ', 'before': {'a': 1, 'b': 2}, 'after': {'a': 1, 'b': 3, 'c': true},
      }, 'en');
      expect((a.label, a.actor, a.target, a.reason, a.hasDiff), ('Setting changed', 'Admin · HQ', 'Karim (FS014)', null, true));
      final d = auditDiff(a.before, a.after);
      expect(d.map((l) => (l.field, l.changed)), [('b', true), ('c', true), ('a', false)]);
      expect(d.first.before, '2');
      expect(d[1].before, isNull);
      final setting = AuditItem.fromJson({'id': '3', 'action': 'settings.changed', 'actor': {'name': 'A'}, 'target': {'type': 'setting', 'id': 'k', 'name': {'en': 'Cash limit'}, 'code': 'cash.limitPoisha'}}, 'en');
      expect(setting.target, 'Cash limit', reason: 'no raw key');
      final bare = AuditItem.fromJson({'id': '2', 'action': 'legacy.x', 'actor': {'name': 'A', 'branchCode': ''}}, 'bn');
      expect((bare.label, bare.group, bare.actor, bare.target, bare.hasDiff), ('legacy.x', 'other', 'A', null, false));
    });
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, String route, {String lang = 'bn', void Function(Harness h)? before}) async {
    final h = Harness(extra: [adminKeepAliveProvider.overrideWithValue(const Duration(milliseconds: 300))]);
    h.api.admin.enabled = true;
    before?.call(h);
    await t.runAsync(() async {
      await h.signIn();
      if (lang != 'bn') await h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang));
    });
    t.view.physicalSize = const Size(412, 1800) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go(route);
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(milliseconds: 400));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('settings: groups with labels and values in words, source, search, changed only, and the sheet', (t) async {
    final h = await open(t, '/admin/settings');
    expect(h.api.requestLog, contains('GET /settings/catalog'));
    expect(find.text('হাজিরা'), findsOneWidget);
    expect(find.text('লেট ধরার আগে ছাড়'), findsOneWidget);
    expect(find.text('15 মিনিট'), findsWidgets);
    expect(find.text('৳60,000'), findsOneWidget);
    expect(find.text('এই ব্রাঞ্চে'), findsOneWidget);
    expect(find.text('লুকানো'), findsOneWidget, reason: 'a sensitive value stays hidden');
    expect(find.text('আর ব্যবহার হয় না'), findsOneWidget);
    expect(find.text('attendance.lateGraceMin'), findsNothing, reason: 'no raw key on the list');

    await t.enterText(find.byKey(const Key('admin-settings-search')), 'ক্যাশ');
    await t.pump();
    expect(find.byKey(const Key('admin-setting-cash.limitPoisha')), findsOneWidget);
    expect(find.byKey(const Key('admin-setting-attendance.lateGraceMin')), findsNothing);
    await t.enterText(find.byKey(const Key('admin-settings-search')), '');
    await t.pump();
    await t.tap(find.byKey(const Key('admin-settings-changed')));
    await t.pump();
    expect(find.byKey(const Key('admin-setting-attendance.selfieRequired')), findsNothing);
    expect(find.byKey(const Key('admin-setting-attendance.lateGraceMin')), findsOneWidget);

    await t.tap(find.byKey(const Key('admin-setting-attendance.lateGraceMin')));
    await settle(t, rounds: 4);
    expect(find.byKey(const Key('admin-setting-sheet-attendance.lateGraceMin')), findsOneWidget);
    expect(find.text('শিফট শুরুর পর এত মিনিট পর্যন্ত লেট ধরা হয় না।'), findsOneWidget);
    expect(find.text('0 থেকে 120'), findsOneWidget);
    expect(find.text('10 মিনিট'), findsOneWidget, reason: 'the default');
    expect(find.text('attendance.lateGraceMin'), findsOneWidget, reason: 'the key, small, in the sheet');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('settings in English use the English labels', (t) async {
    final h = await open(t, '/admin/settings', lang: 'en');
    expect(find.text('Grace before late'), findsOneWidget);
    expect(find.text('Location tracking'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('audit: entries in words, actor · branch → target, group chips filter, and the diff sheet', (t) async {
    final h = await open(t, '/admin/audit');
    expect(find.text('হাজিরা বদলানো হয়েছে'), findsOneWidget);
    expect(find.text('অফিস অ্যাডমিন · HQ → নাঈম ইসলাম (FS023)'), findsOneWidget);
    expect(find.text('Legacy thing'), findsOneWidget, reason: 'an older code still has a label from the server');
    expect(find.text('attendance.override'), findsNothing);
    expect(find.byKey(const Key('admin-audit-groups')), findsOneWidget);

    await t.tap(find.byKey(const Key('admin-audit-group-settings')));
    await settle(t);
    expect(find.byKey(const Key('admin-audit-au-2')), findsOneWidget);
    expect(find.byKey(const Key('admin-audit-au-1')), findsNothing);

    await t.tap(find.byKey(const Key('admin-audit-au-2')));
    await settle(t, rounds: 4);
    expect(find.byKey(const Key('admin-audit-sheet-au-2')), findsOneWidget);
    expect(find.byKey(const Key('admin-audit-diff')), findsOneWidget);
    expect(find.text('5000000'), findsOneWidget);
    expect(find.text('6000000'), findsOneWidget);
    expect(find.bySemanticsLabel('value: 5000000 থেকে 6000000'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}

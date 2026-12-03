import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_domain.dart';

import 'helpers.dart';

/// "Name · branch code" everywhere in Admin (owner request 2026-12-03, contract 1.61.0): the staff directory
/// (`GET /users/directory`) kept per user and refreshed with `since`, and the row's own `branchCode` without it.
void main() {
  group('rules', () {
    const dir = StaffDirEntry(id: 'u1', name: {'bn': 'করিম', 'en': 'Karim'}, branchCode: 'B-03');

    test('the directory name and code win; the row is the fallback; no code twice', () {
      expect(staffLabel(dir, 'old name', lang: 'en'), 'Karim · B-03');
      expect(staffLabel(dir, null, lang: 'bn'), 'করিম · B-03');
      expect(staffLabel(null, 'Mitu', code: 'BRL01'), 'Mitu · BRL01');
      expect(staffLabel(null, 'Mitu · BRL01', code: 'BRL01'), 'Mitu · BRL01');
      expect(staffLabel(null, 'Mitu'), 'Mitu');
      expect(staffLabel(null, '', id: 'u-9'), 'u-9');
      expect(staffLabel(null, ' ', code: ' '), '');
    });

    test('a directory row: home branch code, else the first branch; merge replaces by id', () {
      expect(StaffDirEntry.fromJson({'id': 'a', 'name': 'A', 'homeBranch': {'id': 'b', 'code': 'H1'}, 'branchCodes': ['X']}).branchCode, 'H1');
      expect(StaffDirEntry.fromJson({'id': 'a', 'name': 'A', 'homeBranch': null, 'branchCodes': ['X', 'Y']}).branchCode, 'X');
      final m = mergeDirectory({'a': {'id': 'a', 'name': 'Old'}}, {'items': [{'id': 'a', 'name': 'New'}, {'id': 'b', 'name': 'B'}]});
      expect(m.keys, ['a', 'b']);
      expect(m['a']!['name'], 'New');
    });
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester t, Harness h, String route) async {
    t.view.physicalSize = const Size(412, 1800) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go(route);
    await settle(t);
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(milliseconds: 400));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('staff names carry the branch code on every admin list', (t) async {
    final h = Harness(extra: [adminKeepAliveProvider.overrideWithValue(const Duration(milliseconds: 300))]);
    h.api.admin.enabled = true;
    await t.runAsync(h.signIn);
    await pumpApp(t, h, '/admin/live');
    expect(find.text('রুমা বেগম · PTK02'), findsWidgets);
    for (final (route, label) in [
      ('/admin/attendance', 'মিতু আক্তার · BRL01'),
      ('/admin/staff', 'রুমা বেগম · PTK02'),
      ('/admin/collections', 'সজীব আহমেদ · BRL01'),
      ('/admin/staff/u-fs-021', 'সজীব আহমেদ · BRL01'),
    ]) {
      h.read(routerProvider).go(route);
      await settle(t);
      expect(find.textContaining(label), findsWidgets, reason: route);
    }
    expect(h.api.admin.directoryAsks.first, isNull, reason: 'the first fetch is the full list');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  test('the directory is kept and later asks only for changes since the last answer', () async {
    final h = Harness();
    h.api.admin.enabled = true;
    await h.signIn();
    Future<void> load() async {
      final sub = h.container.listen(adminDirectoryProvider, (_, _) {});
      final before = h.api.admin.directoryAsks.length;
      for (var i = 0; i < 50 && h.api.admin.directoryAsks.length == before; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
      sub.close();
    }

    await load();
    expect(h.api.admin.directoryAsks, [null], reason: 'the first fetch is the full list');
    expect(h.read(adminDirectoryProvider).value?['u-fs-024']?.branchCode, 'PTK02');
    h.api.admin.staff[0]['updatedAt'] = '2099-01-01T00:00:00Z';
    h.api.admin.staff[0]['name'] = {'bn': 'সজীব হাসান', 'en': 'Sajib Hasan'};
    h.container.invalidate(adminDirectoryProvider);
    await load();
    expect(h.api.admin.directoryAsks.length, 2);
    expect(h.api.admin.directoryAsks.last, isNotNull, reason: 'since = the previous serverTime');
    final label = h.read(adminStaffLabelProvider);
    expect(label('u-fs-021', 'x'), 'সজীব হাসান · BRL01');
    expect(label('u-fs-024', 'x'), 'রুমা বেগম · PTK02', reason: 'unchanged rows are kept');
    h.container.dispose();
  });

  testWidgets('without user.view: no directory call; the live rows still show their own branch code', (t) async {
    final h = Harness(extra: [adminKeepAliveProvider.overrideWithValue(const Duration(milliseconds: 300))]);
    h.api.admin.enabled = true;
    h.api.admin.denied.add('user.view');
    await t.runAsync(h.signIn);
    await pumpApp(t, h, '/admin/live');
    expect(h.api.admin.directoryAsks, isEmpty);
    expect(h.api.requestLog.where((r) => r.contains('/users/directory')), isEmpty);
    expect(find.text('সজীব আহমেদ · BRL01'), findsWidgets);
    await close(t, h);
  });
}

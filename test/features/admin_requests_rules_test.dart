import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_requests_domain.dart';

/// FR-M-136: the pure rules of the office's request screens (contract 1.48.0 `Request`, `RequestPage.counts`).
void main() {
  Map<String, Object?> request({String id = 'rq-1', String status = 'open', String level = 'area_manager', Map<String, Object?>? assignee, String creator = 'u-fs-021', int version = 2, String updatedAt = '2026-11-15T04:00:00Z'}) => {
        'id': id, 'clientId': 'cl-1', 'type': 'complaint', 'priority': level == 'super_admin' ? 'important' : 'normal', //
        'title': 'রাস্তা ভাঙা', 'body': 'দোকানে যাওয়া যায় না', 'branchId': 'br-01',
        'createdBy': {'id': creator, 'name': 'সজীব আহমেদ'}, 'createdAt': '2026-11-14T03:00:00Z', 'createdDate': '2026-11-14',
        'status': status, 'currentQueue': assignee == null ? level : 'assignee', 'level': level, 'assignee': assignee,
        'resolutionNote': status == 'resolved' ? 'ঠিক করা হয়েছে' : null, 'photoMediaIds': ['m-1', 'm-2'],
        'timeline': [
          {'id': 'e2', 'kind': 'forwarded', 'at': '2026-11-14T05:00:00Z', 'actor': {'id': 'u-am', 'name': 'অফিস'}, 'note': 'দেখুন', 'to': {'queue': 'assignee', 'user': {'id': 'u-me', 'name': 'রাকিব'}}},
          {'id': 'e1', 'kind': 'created', 'at': '2026-11-14T03:00:00Z', 'actor': {'id': creator, 'name': 'সজীব আহমেদ'}, 'to': {'queue': 'area_manager', 'user': null}},
          'bad',
        ],
        'updatedAt': updatedAt, 'version': version,
      };

  test('a Request is read as the office sees it; the timeline is oldest first and a bad step is skipped', () {
    final r = AdminRequest.fromJson(request(assignee: {'id': 'u-me', 'name': 'রাকিব'}));
    expect(r.title, 'রাস্তা ভাঙা');
    expect(r.body, 'দোকানে যাওয়া যায় না');
    expect(r.createdBy, (id: 'u-fs-021', name: 'সজীব আহমেদ'));
    expect(r.assignee?.name, 'রাকিব');
    expect(r.queue, 'assignee');
    expect(r.photoCount, 2);
    expect(r.important, isFalse);
    expect(r.timeline.map((e) => e.type), ['created', 'forwarded']);
    expect(r.timeline.last.toName, 'রাকিব');
    expect(r.timeline.first.toQueue, 'area_manager');
    expect(r.age(DateTime.utc(2026, 11, 14, 6)), const Duration(hours: 3));
    expect(r.age(DateTime.utc(2026, 11, 13)), Duration.zero, reason: 'a clock behind the server never shows a negative age');
  });

  test('the tabs ask the statuses of the contract; "assigned to me" adds assigneeId=me', () {
    expect(requestTabStatus(RequestTab.action), 'open,reopened,forwarded,in_progress');
    expect(requestTabStatus(RequestTab.mine), requestTabStatus(RequestTab.action));
    expect(requestTabStatus(RequestTab.resolved), 'resolved');
    expect(requestTabStatus(RequestTab.closed), 'closed');
    expect(requestTabAssignee(RequestTab.mine), 'me');
    expect(requestTabAssignee(RequestTab.action), isNull);
    expect(requestTabOf('closed'), RequestTab.closed);
    expect(requestTabOf('nope'), isNull);
  });

  test('counts: needs action is every status still waiting; mine comes from its own read', () {
    final c = RequestCounts.fromJson({'open': 2, 'in_progress': 1, 'forwarded': 3, 'reopened': 1, 'resolved': 4, 'closed': 5, 'x': 'bad'}, mine: 2);
    expect(c.of(RequestTab.action), 7);
    expect(c.of(RequestTab.mine), 2);
    expect(c.of(RequestTab.resolved), 4);
    expect(c.of(RequestTab.closed), 5);
    expect(RequestCounts.fromJson(null).of(RequestTab.action), 0);
  });

  group('rights (FR-REQ-004)', () {
    RequestRights rights(Map<String, Object?> j, {String? me = 'u-me', bool manage = true, bool important = false}) =>
        RequestRights.of(AdminRequest.fromJson(j), me: me, manage: manage, important: important);

    test('request.manage works an open request at area manager level', () {
      final r = rights(request());
      expect([r.comment, r.assign, r.forward, r.resolve, r.close, r.reopen], [true, true, true, true, true, false]);
    });

    test('at super admin level only request.important.manage acts', () {
      expect(rights(request(level: 'super_admin')).anyAction, isFalse);
      expect(rights(request(level: 'super_admin')).comment, isTrue);
      expect(rights(request(level: 'super_admin'), important: true).forward, isTrue);
    });

    test('without request.manage: comment only, unless I hold it or made it', () {
      final plain = rights(request(), manage: false);
      expect(plain.anyAction, isFalse);
      expect(plain.comment, isTrue);
      final mine = rights(request(assignee: {'id': 'u-me', 'name': 'রাকিব'}), manage: false);
      expect([mine.resolve, mine.assign, mine.close], [true, false, false], reason: 'the assignee may resolve');
      final made = rights(request(creator: 'u-me', status: 'resolved'), manage: false);
      expect([made.reopen, made.close, made.resolve], [true, true, false], reason: 'the creator may reopen or withdraw');
    });

    test('resolved can be closed or reopened; closed takes no comment and can only be reopened', () {
      final resolved = rights(request(status: 'resolved'));
      expect([resolved.comment, resolved.assign, resolved.resolve, resolved.close, resolved.reopen], [true, false, false, true, true]);
      final closed = rights(request(status: 'closed'));
      expect([closed.comment, closed.close, closed.reopen], [false, false, true]);
    });
  });

  test('notes: forward, resolve and reopen need 1–1000 characters; assign and close may be empty', () {
    expect(requiredRequestNote('   '), isNull);
    expect(requiredRequestNote(' ঠিক আছে '), 'ঠিক আছে');
    expect(requiredRequestNote('x' * 1001), isNull);
    expect(optionalRequestNote('  '), isNull);
    expect(optionalRequestNote(' দেখুন '), 'দেখুন');
  });

  test('of two answers the later version wins', () {
    final a = AdminRequest.fromJson(request(version: 2));
    final b = AdminRequest.fromJson(request(status: 'resolved', version: 3));
    expect(newerRequest(a, b).status, 'resolved');
    expect(newerRequest(b, a).status, 'resolved');
    expect(newerRequest(a, null), same(a));
    expect(newerRequest(a, AdminRequest.fromJson(request(id: 'rq-2', version: 9))), same(a));
  });
}

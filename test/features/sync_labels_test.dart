import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/sync/src/sync_centre.dart';
import 'package:staff_app/l10n/app_localizations_bn.dart';

/// UX audit 2026-12-13: every type of the contract's `SyncMutation.entity` enum has its own name in the sync centre;
/// before, nine of them (requests, prospects, phone numbers, …) were all "অন্যান্য".
void main() {
  // Contract SyncMutation.entity (field-api openapi.yaml), as pinned.
  const contract = [
    'visit', 'collection', 'note', 'promise', 'promise_cancel', 'deposit', 'attendance_event', 'tag', 'location_proposal', //
    'visit_checkout', 'visit_photo', 'handover_decision', 'cash_closing', 'contact_attempt', 'broadcast_ack',
    'task_resolve_request', 'attendance_selfie', 'customer_phone', 'customer_phone_edit', 'collection_withdraw',
    'collection_edit', 'place', 'place_edit', 'place_move_request', 'prospect', 'request', 'request_comment',
    'customer_secondary_address',
  ];

  test('every contract entity has its own name, never "other"', () {
    final l = AppLocalizationsBn();
    for (final e in contract) {
      expect(syncEntityLabel(l, e), isNot(l.syncEntityOther), reason: e);
    }
    expect(syncEntityLabel(l, 'something_new'), l.syncEntityOther);
  });

  test('a change to a collection is named and drawn as the collection (money)', () {
    final l = AppLocalizationsBn();
    for (final e in ['collection_edit', 'collection_withdraw']) {
      expect(syncEntityLabel(l, e), l.syncEntityCollection);
      expect(syncEntityIcon(e), syncEntityIcon('collection'));
    }
  });

  test('the list above is the pinned contract enum (docs/contract/openapi.yaml)', () {
    final yaml = File('docs/contract/openapi.yaml').readAsStringSync();
    final at = yaml.indexOf('\n    SyncMutation:');
    final m = RegExp(r'entity:\s*\{[^}]*enum:\s*\[([^\]]*)\]').firstMatch(yaml.substring(at, at + 3000))!;
    final pinned = m.group(1)!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
    expect(contract.toSet(), pinned, reason: 'a new contract type needs a name in syncEntityLabel and here');
  });
}

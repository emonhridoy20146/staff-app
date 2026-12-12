import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show BuildContext;
import 'package:staff_app/core/media/media.dart' show FakePhotoCapturer, mediaServiceProvider;
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/sync/outbox.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/visits/src/visits.dart';

import 'helpers.dart';

/// FR-M-112 (owner report 2026-12-12, "three visits were refused"): a visit with a photo used to queue a second
/// `visit` mutation (`op: update`, `{clientId, photoMediaIds}`) once the photo was on the server. field-api reads
/// every `visit` mutation as a new visit, so that one was always refused and stood in Problems as a visit.
void main() {
  late Harness h;
  setUp(() => h = Harness());

  Future<Customer> customer() async => (await h.read(customerRepositoryProvider).watchAll().first).first;

  test('a visit with a photo and a note: one visit mutation, nothing refused, the photo ids stay on the visit', () async {
    await h.signIn();
    final c = await customer();
    final photo = await FakePhotoCapturer().capture(_NoContext());
    final saved = await h.read(visitServiceProvider).record(customer: c, outcome: 'not_home', fix: null, geoReason: 'no_fix', photo: photo, note: 'gate locked');
    expect(saved.photoSaved, isTrue);
    await h.read(syncEngineProvider).syncNow();
    await h.read(mediaServiceProvider).uploadPending();
    await h.read(syncEngineProvider).syncNow();

    final db = h.read(databaseProvider);
    final visits = await (db.select(db.outbox)..where((t) => t.entity.equals('visit'))).get();
    expect([for (final v in visits) (v.op, v.state)], [('create', 'done')], reason: 'no photo-link mutation is queued');
    expect(await OutboxReader(db).watchFailedCount().first, 0);
    final row = await (db.select(db.visits)..where((t) => t.clientId.equals(saved.id))).getSingle();
    expect(row.syncState, 'synced');
    expect((jsonDecode(row.photoMediaClientIdsJson) as List), hasLength(1), reason: 'kept for when field-api can take the link');
    final note = await (db.select(db.outbox)..where((t) => t.entity.equals('note'))).getSingle();
    expect(note.state, 'done');
    expect(jsonDecode(note.dependsOnJson), [saved.id]);
  });

  test('a photo the phone cannot read: the visit and its note are still saved, and the caller is told', () async {
    await h.signIn();
    final c = await customer();
    final saved = await h.read(visitServiceProvider).record(customer: c, outcome: 'refused', fix: null, geoReason: 'no_fix', photo: Uint8List.fromList([1, 2, 3]), note: 'will not pay');
    expect(saved.photoSaved, isFalse);
    final db = h.read(databaseProvider);
    expect(await (db.select(db.visits)..where((t) => t.clientId.equals(saved.id))).getSingleOrNull(), isNotNull);
    expect((await (db.select(db.outbox)..where((t) => t.entity.isIn(['visit', 'note']))).get()).map((r) => r.entity).toSet(), {'visit', 'note'});
    expect(await db.select(db.mediaQueue).get(), isEmpty);
  });

  test('the server reads a visit update as a new visit and refuses it (what the old photo link met)', () async {
    await h.signIn();
    await h.read(outboxWriterProvider).enqueue(mutationId: '019b0000-0000-7000-8000-000000000001', entity: 'visit', op: 'update', payload: {'clientId': 'x', 'photoMediaIds': ['m1']});
    await h.read(syncEngineProvider).syncNow();
    final db = h.read(databaseProvider);
    final row = await (db.select(db.outbox)..where((t) => t.op.equals('update'))).getSingle();
    expect(row.state, 'failed');
    expect(row.lastError, contains('VALIDATION_FAILED'));
    expect(isVisitPhotoLink(row.entity, row.op), isTrue);
    expect(isVisitPhotoLink('visit', 'create'), isFalse);
  });
}

class _NoContext extends Fake implements BuildContext {}

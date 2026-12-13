import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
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

  test('a visit with a photo and a note: the visit, then its photo link as visit_photo; nothing refused', () async {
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
    expect([for (final v in visits) (v.op, v.state)], [('create', 'done')], reason: 'no second visit mutation');
    final link = await (db.select(db.outbox)..where((t) => t.entity.equals('visit_photo'))).getSingle();
    final payload = jsonDecode(link.payloadJson) as Map;
    expect([link.state, payload['visitClientId'], (payload['photoMediaIds'] as List).length, jsonDecode(link.dependsOnJson)], ['done', saved.id, 1, [saved.id]]);
    expect(h.api.visitPhotoLinks[saved.id], hasLength(1), reason: 'the server has the photo on the visit');
    expect(await OutboxReader(db).watchFailedCount().first, 0);
    final row = await (db.select(db.visits)..where((t) => t.clientId.equals(saved.id))).getSingle();
    expect(row.syncState, 'synced');
    expect((jsonDecode(row.photoMediaClientIdsJson) as List), hasLength(1));
    final note = await (db.select(db.outbox)..where((t) => t.entity.equals('note'))).getSingle();
    expect(note.state, 'done');
    expect(jsonDecode(note.dependsOnJson), [saved.id]);

    // Told again about the same photos (app open, a second confirm): nothing new is queued.
    await linkVisitPhotos(h.read(outboxWriterProvider), db, saved.id, (jsonDecode(row.photoMediaClientIdsJson) as List).cast<String>());
    expect(await resendVisitPhotoLinks(h.read(outboxWriterProvider), db), 0);
    expect(await (db.select(db.outbox)..where((t) => t.entity.equals('visit_photo'))).get(), hasLength(1));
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

  test('links an older build left behind go up on app open: the refused one with its own id, the missing one as visit_photo', () async {
    await h.signIn();
    final db = h.read(databaseProvider);
    final c = await customer();
    // 1. Refused under the old server: a `visit` update with only the visit's id and the photo ids.
    const oldId = '019b0000-0000-7000-8000-000000000001';
    final v1 = await h.read(visitServiceProvider).record(customer: c, outcome: 'not_home', fix: null, geoReason: 'no_fix');
    await h.read(outboxWriterProvider).enqueue(mutationId: oldId, entity: 'visit', op: 'update', payload: {'clientId': v1.id, 'photoMediaIds': ['m-old']});
    await (db.update(db.outbox)..where((t) => t.mutationId.equals(oldId))).write(const OutboxCompanion(state: Value('failed'), lastError: Value('VALIDATION_FAILED: customerId')));
    await (db.update(db.visits)..where((t) => t.clientId.equals(v1.id))).write(const VisitsCompanion(photoMediaClientIdsJson: Value('["m-old"]')));
    // 2. Saved while the app sent no link at all: the photo ids are only on the visit row.
    final v2 = await h.read(visitServiceProvider).record(customer: c, outcome: 'refused', fix: null, geoReason: 'no_fix');
    await (db.update(db.visits)..where((t) => t.clientId.equals(v2.id))).write(const VisitsCompanion(photoMediaClientIdsJson: Value('["m-new"]')));
    expect(isVisitPhotoLink('visit', 'update'), isTrue);
    expect(isVisitPhotoLink('visit_photo', 'create'), isTrue);
    expect(isVisitPhotoLink('visit', 'create'), isFalse);

    expect(await resendVisitPhotoLinks(h.read(outboxWriterProvider), db), 2);
    await h.read(syncEngineProvider).syncNow();
    final old = await (db.select(db.outbox)..where((t) => t.mutationId.equals(oldId))).getSingle();
    expect(old.state, 'done', reason: 'the same mutation, accepted by 1.83.0');
    expect(h.api.visitPhotoLinks, {v1.id: ['m-old'], v2.id: ['m-new']});
    expect(await OutboxReader(db).watchFailedCount().first, 0);
    // Only once: a link refused again later is not put back by itself.
    expect(await resendVisitPhotoLinks(h.read(outboxWriterProvider), db), 0);
  });
}

class _NoContext extends Fake implements BuildContext {}

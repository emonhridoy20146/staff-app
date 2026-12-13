import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import '../../customers/customers.dart';
import 'application/record_collection.dart';
import 'data/collection_repository.dart';

final collectionRepositoryProvider = Provider<CollectionRepository>((ref) => CollectionRepository(ref.watch(databaseProvider), ref.watch(clockProvider)));

final receiptAllocatorProvider = Provider<ReceiptAllocator>((ref) => ReceiptAllocator(ref.watch(databaseProvider)));

final recordCollectionProvider = Provider<RecordCollection>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return RecordCollection(
    db: ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    outbox: ref.watch(outboxWriterProvider),
    receipts: ref.watch(receiptAllocatorProvider),
    customers: ref.watch(customerRepositoryProvider),
    kickSync: () => unawaited(engine.kick(reason: 'money')),
    fallbackReceiptPrefix: 'DEV-${ref.watch(deviceIdentityProvider).deviceId.substring(0, 6).toUpperCase()}',
  );
});

final todayTotalsProvider = StreamProvider<DayTotals>((ref) => ref.watch(collectionRepositoryProvider).watchTodayTotals(ref.watch(businessDateProvider)));
final todayCollectionsProvider = StreamProvider<List<CollectionRow>>((ref) => ref.watch(collectionRepositoryProvider).watchToday(ref.watch(businessDateProvider)));
final collectionProblemsProvider = StreamProvider<List<CollectionRow>>((ref) => ref.watch(collectionRepositoryProvider).watchProblems());

/// FR-M-059: my mobile banking / bank collections still in my hand (they go with the next deposit).
final nonCashInHandProvider = StreamProvider<List<CollectionRow>>((ref) => ref.watch(collectionRepositoryProvider).watchNonCashInHand());

/// FR-M-049: my cash collections still in hand, from this phone's copy (works offline).
final cashInHandLocalProvider = StreamProvider<List<CollectionRow>>((ref) => ref.watch(collectionRepositoryProvider).watchCashInHand());

/// FR-M-059: server ids of my collections a deposit has handed in (saved on this phone or known from
/// the server). Such a collection is locked: no change, no delete.
final depositLockedIdsProvider = StreamProvider<Set<String>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.selectOnly(db.collections)
        ..addColumns([db.collections.serverId])
        ..where(db.collections.depositId.isNotNull() & db.collections.serverId.isNotNull()))
      .watch()
      .map((rows) => {for (final r in rows) r.read(db.collections.serverId)!});
});

/// One of my collections by its client id, or by the server's id (a notification only knows that one).
final collectionProvider = StreamProvider.family<CollectionRow?, String>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.collections)
        ..where((t) => t.clientId.equals(id) | t.serverId.equals(id))
        ..limit(1))
      .watch()
      .map((rows) => rows.isEmpty ? null : rows.first);
});

/// Keeps receipt blocks topped up whenever a sync succeeds (online).
final receiptTopUpProvider = Provider<void>((ref) {
  final sub = ref.watch(syncEngineProvider).status.listen((s) async {
    if (s.running || s.lastErrorCode != null || s.lastSuccessAt == null) return;
    try {
      await ref.read(receiptAllocatorProvider).topUp(
            ref.read(fieldApiProvider),
            deviceId: ref.read(deviceIdentityProvider).deviceId,
            businessDate: ref.read(clockProvider).businessDate(),
          );
    } catch (_) {}
  });
  ref.onDispose(sub.cancel);
});

/// Online receipt numbers left for today (Today banner when low).
final receiptsRemainingProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final today = ref.watch(businessDateProvider);
  final alloc = ref.watch(receiptAllocatorProvider);
  return (db.select(db.receiptBlocks)..where((t) => t.businessDate.equals(today))).watch().asyncMap((_) => alloc.remaining(today));
});

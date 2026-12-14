import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';

/// Every released schema upgrades to the current one (v31) and
/// existing rows survive.
void main() {
  test('migrates a 0.1.0 database to the current schema without losing outbox rows', () async {
    final dir = await Directory.systemTemp.createTemp('mig');
    final file = File('${dir.path}/app.db');

    // Build a v1-shaped file: current schema minus what v2 added.
    final v1 = AppDatabase(NativeDatabase(file));
    await v1.customStatement('SELECT 1');
    await _dropV12(v1);
    await _dropV11(v1);
    await _dropV10(v1);
    await _dropV9(v1);
    await _dropV8(v1);
    await _dropV7(v1);
    await v1.customStatement('DROP TABLE broadcasts');
    await v1.customStatement('ALTER TABLE location_proposals DROP COLUMN method');
    await v1.customStatement('ALTER TABLE location_proposals DROP COLUMN device_geo_json');
    await v1.customStatement('DROP TABLE contact_attempts');
    await v1.customStatement('DROP INDEX IF EXISTS idx_location_queue_t');
    await v1.customStatement('ALTER TABLE location_proposals DROP COLUMN decision_reason');
    await v1.customStatement('DROP TABLE cowork_sessions');
    await v1.customStatement('ALTER TABLE visits DROP COLUMN user_id');
    await v1.customStatement('ALTER TABLE visits DROP COLUMN co_work_session_id');
    await v1.customStatement('ALTER TABLE visits DROP COLUMN co_work_participant_ids_json');
    await v1.customStatement(
        "INSERT INTO location_proposals (client_id, customer_id, lat, lng, accuracy_m) VALUES ('p-1', 'c-1', 22.7, 90.35, 9)");
    await v1.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('m-1', 'collection', 'create', '{}', 0)");
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    final v2 = AppDatabase(NativeDatabase(file));
    expect(v2.schemaVersion, 31);
    expect(await v2.select(v2.coworkSessions).get(), isEmpty);
    final props = await v2.select(v2.locationProposals).get();
    expect(props.single.decisionReason, isNull);
    expect(await v2.select(v2.contactAttempts).get(), isEmpty);
    final idx = await v2.customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_location_queue_t'").get();
    expect(idx, hasLength(1));
    final ob = await v2.select(v2.outbox).get();
    expect(ob.single.mutationId, 'm-1');
    expect(ob.single.state, 'pending');
    await v2.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.2.0 (schema 2) database: adds decision_reason, keeps proposals', () async {
    final dir = await Directory.systemTemp.createTemp('mig2');
    final file = File('${dir.path}/app.db');
    final v2 = AppDatabase(NativeDatabase(file));
    await v2.customStatement('SELECT 1');
    await _dropV12(v2);
    await _dropV11(v2);
    await _dropV10(v2);
    await _dropV9(v2);
    await _dropV8(v2);
    await _dropV7(v2);
    await v2.customStatement('DROP TABLE broadcasts');
    await v2.customStatement('ALTER TABLE contact_attempts DROP COLUMN target');
    await v2.customStatement('ALTER TABLE location_proposals DROP COLUMN method');
    await v2.customStatement('ALTER TABLE location_proposals DROP COLUMN device_geo_json');
    await v2.customStatement('ALTER TABLE location_proposals DROP COLUMN decision_reason');
    await v2.customStatement('DROP TABLE cowork_sessions');
    await v2.customStatement('ALTER TABLE visits DROP COLUMN user_id');
    await v2.customStatement('ALTER TABLE visits DROP COLUMN co_work_session_id');
    await v2.customStatement('ALTER TABLE visits DROP COLUMN co_work_participant_ids_json');
    await v2.customStatement(
        "INSERT INTO location_proposals (client_id, customer_id, lat, lng, accuracy_m) VALUES ('p-2', 'c-2', 22.7, 90.35, 9)");
    await v2.customStatement('PRAGMA user_version = 2');
    await v2.close();

    final v3 = AppDatabase(NativeDatabase(file));
    final props = await v3.select(v3.locationProposals).get();
    expect(props.single.clientId, 'p-2');
    expect(props.single.decisionReason, isNull);
    await v3.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.5.0 (schema 3) database: adds co-work table and visit columns, keeps visits and queue', () async {
    final dir = await Directory.systemTemp.createTemp('mig3');
    final file = File('${dir.path}/app.db');
    final v3 = AppDatabase(NativeDatabase(file));
    await v3.customStatement('SELECT 1');
    await _dropV12(v3);
    await _dropV11(v3);
    await _dropV10(v3);
    await _dropV9(v3);
    await _dropV8(v3);
    await _dropV7(v3);
    await v3.customStatement('DROP TABLE broadcasts');
    await v3.customStatement('ALTER TABLE contact_attempts DROP COLUMN target');
    await v3.customStatement('ALTER TABLE location_proposals DROP COLUMN method');
    await v3.customStatement('ALTER TABLE location_proposals DROP COLUMN device_geo_json');
    await v3.customStatement('DROP TABLE cowork_sessions');
    await v3.customStatement('ALTER TABLE visits DROP COLUMN user_id');
    await v3.customStatement('ALTER TABLE visits DROP COLUMN co_work_session_id');
    await v3.customStatement('ALTER TABLE visits DROP COLUMN co_work_participant_ids_json');
    await v3.customStatement(
        "INSERT INTO visits (client_id, customer_id, check_in_at, outcome) VALUES ('v-1', 'c-1', 0, 'not_home')");
    await v3.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('v-1', 'visit', 'create', '{}', 0)");
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final v4 = AppDatabase(NativeDatabase(file));
    final visits = await v4.select(v4.visits).get();
    expect(visits.single.clientId, 'v-1');
    expect(visits.single.coWorkSessionId, isNull);
    expect(visits.single.userId, isNull);
    expect(await v4.select(v4.coworkSessions).get(), isEmpty);
    expect((await v4.select(v4.outbox).get()).single.mutationId, 'v-1');
    await v4.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.7.0 (schema 4) database: map pin columns, old proposals stay GPS and keep their outbox row', () async {
    final dir = await Directory.systemTemp.createTemp('mig4');
    final file = File('${dir.path}/app.db');
    final v4 = AppDatabase(NativeDatabase(file));
    await v4.customStatement('SELECT 1');
    await _dropV12(v4);
    await _dropV11(v4);
    await _dropV10(v4);
    await _dropV9(v4);
    await _dropV8(v4);
    await _dropV7(v4);
    await v4.customStatement('DROP TABLE broadcasts');
    await v4.customStatement('ALTER TABLE contact_attempts DROP COLUMN target');
    await v4.customStatement('ALTER TABLE location_proposals DROP COLUMN method');
    await v4.customStatement('ALTER TABLE location_proposals DROP COLUMN device_geo_json');
    await v4.customStatement(
        "INSERT INTO location_proposals (client_id, customer_id, lat, lng, accuracy_m, sync_state) VALUES ('p-4', 'c-4', 22.7, 90.35, 9, 'queued')");
    await v4.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('p-4', 'location_proposal', 'create', '{}', 0)");
    await v4.customStatement('PRAGMA user_version = 4');
    await v4.close();

    final v5 = AppDatabase(NativeDatabase(file));
    final p = (await v5.select(v5.locationProposals).get()).single;
    expect(p.clientId, 'p-4');
    expect(p.method, 'gps');
    expect(p.deviceGeoJson, isNull);
    expect(p.accuracyM, 9);
    expect((await v5.select(v5.outbox).get()).single.mutationId, 'p-4');
    await v5.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.8.0 (schema 5) database: notices table and call target, old calls were to the customer', () async {
    final dir = await Directory.systemTemp.createTemp('mig5');
    final file = File('${dir.path}/app.db');
    final v5 = AppDatabase(NativeDatabase(file));
    await v5.customStatement('SELECT 1');
    await _dropV12(v5);
    await _dropV11(v5);
    await _dropV10(v5);
    await _dropV9(v5);
    await _dropV8(v5);
    await _dropV7(v5);
    await v5.customStatement('DROP TABLE broadcasts');
    await v5.customStatement('ALTER TABLE contact_attempts DROP COLUMN target');
    await v5.customStatement(
        "INSERT INTO contact_attempts (client_id, customer_id, channel, at, phone_index, sync_state) VALUES ('ca-5', 'c-5', 'call', 0, 1, 'queued')");
    await v5.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('ca-5', 'contact_attempt', 'create', '{}', 0)");
    await v5.customStatement('PRAGMA user_version = 5');
    await v5.close();

    final v6 = AppDatabase(NativeDatabase(file));
    final a = (await v6.select(v6.contactAttempts).get()).single;
    expect(a.clientId, 'ca-5');
    expect(a.target, 'customer');
    expect(a.phoneIndex, 1);
    expect(await v6.select(v6.broadcasts).get(), isEmpty);
    expect((await v6.select(v6.outbox).get()).single.mutationId, 'ca-5');
    await v6.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.9.0 (schema 6) database: ERP invoice columns get their defaults, cached plans and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig6');
    final file = File('${dir.path}/app.db');
    final v6 = AppDatabase(NativeDatabase(file));
    await v6.customStatement('SELECT 1');
    await _dropV12(v6);
    await _dropV11(v6);
    await _dropV10(v6);
    await _dropV9(v6);
    await _dropV8(v6);
    await _dropV7(v6);
    await v6.customStatement("INSERT INTO customers (server_id, code, name_bn) VALUES ('c-6', 'C-6', 'গ্রাহক')");
    await v6.customStatement(
        'INSERT INTO plans (erp_plan_id, customer_id, product, start_date, final_due_date, installment_count, total_payable_poisha, paid_poisha, outstanding_poisha, status) '
        "VALUES ('pl-6', 'c-6', 'Fridge', '2026-01-01', '2026-12-01', 12, 1200000, 300000, 900000, 'active')");
    await v6.customStatement(
        "INSERT INTO schedule_lines (erp_plan_id, seq, due_date, amount_poisha, paid_poisha, status) VALUES ('pl-6', 1, '2026-02-01', 100000, 100000, 'paid')");
    await v6.customStatement(
        "INSERT INTO erp_payments (erp_payment_id, customer_id, plan_id, date, amount_poisha, method, source) VALUES ('ep-6', 'c-6', 'pl-6', '2026-02-01', 100000, 'cash', 'office')");
    await v6.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-6', 'collection', 'create', '{}', 0)");
    await v6.customStatement('PRAGMA user_version = 6');
    await v6.close();

    final v7 = AppDatabase(NativeDatabase(file));
    final c = (await v7.select(v7.customers).get()).single;
    expect(c.serverId, 'c-6');
    expect(c.detailedAddress, isNull);
    expect(c.erpRiskJson, isNull);
    final plan = (await v7.select(v7.plans).get()).single;
    expect(plan.erpPlanId, 'pl-6');
    expect(plan.kind, 'installment');
    expect(plan.invoiceNo, isNull);
    expect(plan.writtenOffPoisha, 0);
    expect(plan.outstandingPoisha, 900000);
    final line = (await v7.select(v7.scheduleLines).get()).single;
    expect(line.rolled, isFalse);
    expect(line.lateFeePoisha, 0);
    final pay = (await v7.select(v7.erpPayments).get()).single;
    expect(pay.advance, isFalse);
    expect(pay.discountPoisha, 0);
    expect(pay.collectorName, isNull);
    expect((await v7.select(v7.outbox).get()).single.mutationId, 'col-6');
    await v7.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.10.x (schema 7) database: branch and assignee columns, a fresh snapshot is asked for, the outbox stays', () async {
    final dir = await Directory.systemTemp.createTemp('mig7');
    final file = File('${dir.path}/app.db');
    final v7 = AppDatabase(NativeDatabase(file));
    await v7.customStatement('SELECT 1');
    await _dropV12(v7);
    await _dropV11(v7);
    await _dropV10(v7);
    await _dropV9(v7);
    await _dropV8(v7);
    await v7.customStatement("INSERT INTO customers (server_id, code, name_bn, assignee_id) VALUES ('c-7', 'C-7', 'গ্রাহক', 'u-1')");
    await v7.customStatement("INSERT INTO sync_state (id, pull_cursor, bootstrap_done) VALUES (1, 's_42', 1)");
    await v7.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-7', 'collection', 'create', '{}', 0)");
    await v7.customStatement('PRAGMA user_version = 7');
    await v7.close();

    final v8 = AppDatabase(NativeDatabase(file));
    final c = (await v8.select(v8.customers).get()).single;
    expect(c.serverId, 'c-7');
    expect(c.assigneeId, 'u-1');
    expect(c.branchId, isNull);
    expect(c.assigneeName, isNull);
    final meta = (await v8.select(v8.syncMeta).get()).single;
    expect(meta.bootstrapDone, isFalse); // the next sync bootstraps the whole branch
    expect(meta.pullCursor, 's_42');
    expect((await v8.select(v8.outbox).get()).single.mutationId, 'col-7');
    expect(await v8.select(v8.tasks).get(), isEmpty); // the tasks table came with the same update
    await v8.close();
    await dir.delete(recursive: true);
  });

  test('migrates a 0.11.x (schema 8) database: tasks table is added, customers, the outbox and the finished sync stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig8');
    final file = File('${dir.path}/app.db');
    final v8 = AppDatabase(NativeDatabase(file));
    await v8.customStatement('SELECT 1');
    await _dropV12(v8);
    await _dropV11(v8);
    await _dropV10(v8);
    await _dropV9(v8);
    await v8.customStatement("INSERT INTO customers (server_id, code, name_bn, branch_id, branch_code) VALUES ('c-8', 'C-8', 'গ্রাহক', 'b-1', 'PTK')");
    await v8.customStatement("INSERT INTO sync_state (id, pull_cursor, bootstrap_done) VALUES (1, 's_99', 1)");
    await v8.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-8', 'collection', 'create', '{}', 0)");
    await v8.customStatement('PRAGMA user_version = 8');
    await v8.close();

    final v9 = AppDatabase(NativeDatabase(file));
    expect(v9.schemaVersion, 31);
    expect(await v9.select(v9.tasks).get(), isEmpty);
    // The new table works, with its defaults.
    await v9.into(v9.tasks).insert(TasksCompanion.insert(serverId: 't-1', title: 'কাজ', createdAt: DateTime.utc(2026, 11, 18)));
    final t = (await v9.select(v9.tasks).get()).single;
    expect(t.status, 'open');
    expect(t.resolveState, 'none');
    expect(t.eventsJson, '[]');
    expect((await v9.select(v9.customers).get()).single.branchCode, 'PTK');
    final meta = (await v9.select(v9.syncMeta).get()).single;
    expect(meta.bootstrapDone, isTrue); // no new snapshot is forced for tasks
    expect(meta.pullCursor, 's_99');
    expect((await v9.select(v9.outbox).get()).single.mutationId, 'col-8');
    await v9.close();
    await dir.delete(recursive: true);
  });
  test('migrates a 0.12.x / 0.13.0 (schema 9) database: overtime and over-break columns are added with 0, days, tasks and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig9');
    final file = File('${dir.path}/app.db');
    final v9 = AppDatabase(NativeDatabase(file));
    await v9.customStatement('SELECT 1');
    await _dropV12(v9);
    await _dropV11(v9);
    await _dropV10(v9);
    await v9.customStatement("INSERT INTO attendance_day (business_date, status, break_min, late_min) VALUES ('2026-11-20', 'off_duty', 70, 25)");
    await v9.customStatement("INSERT INTO tasks (server_id, title, created_at) VALUES ('t-9', 'কাজ', 0)");
    await v9.customStatement("INSERT INTO sync_state (id, pull_cursor, bootstrap_done) VALUES (1, 's_120', 1)");
    await v9.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-9', 'collection', 'create', '{}', 0)");
    await v9.customStatement('PRAGMA user_version = 9');
    await v9.close();

    final v10 = AppDatabase(NativeDatabase(file));
    expect(v10.schemaVersion, 31);
    final day = (await v10.select(v10.attendanceDays).get()).single;
    expect(day.businessDate, '2026-11-20');
    expect(day.lateMin, 25);
    expect(day.breakMin, 70);
    expect(day.overtimeMin, 0); // filled by the next pull
    expect(day.overBreakMin, 0);
    // the new columns take values
    await v10.into(v10.attendanceDays).insertOnConflictUpdate(AttendanceDaysCompanion.insert(businessDate: '2026-11-21', status: 'off_duty', overtimeMin: const Value(45), overBreakMin: const Value(12)));
    final today = (await v10.select(v10.attendanceDays).get()).firstWhere((d) => d.businessDate == '2026-11-21');
    expect(today.overtimeMin, 45);
    expect(today.overBreakMin, 12);
    expect((await v10.select(v10.tasks).get()).single.serverId, 't-9');
    final meta = (await v10.select(v10.syncMeta).get()).single;
    expect(meta.bootstrapDone, isTrue); // no new snapshot is forced
    expect(meta.pullCursor, 's_120');
    expect((await v10.select(v10.outbox).get()).single.mutationId, 'col-9');
    await v10.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 10 database: schedule lines get paid-on, days late, missed and payments; nothing else moves', () async {
    final dir = await Directory.systemTemp.createTemp('mig10');
    final file = File('${dir.path}/app.db');
    final v10 = AppDatabase(NativeDatabase(file));
    await v10.customStatement('SELECT 1');
    await _dropV12(v10);
    await _dropV11(v10);
    await v10.customStatement("INSERT INTO schedule_lines (erp_plan_id, seq, due_date, amount_poisha, paid_poisha, status) VALUES ('p-1', 1, '2026-10-05', 500000, 500000, 'paid')");
    await v10.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-10', 'collection', 'create', '{}', 0)");
    await v10.customStatement('PRAGMA user_version = 10');
    await v10.close();

    final v11 = AppDatabase(NativeDatabase(file));
    expect(v11.schemaVersion, 31);
    final line = (await v11.select(v11.scheduleLines).get()).single;
    expect([line.seq, line.amountPoisha, line.paidPoisha], [1, 500000, 500000]);
    expect(line.paidOn, isNull);
    expect(line.daysLate, 0);
    expect(line.missed, isFalse);
    expect(line.paymentsJson, isNull);
    expect((await v11.select(v11.outbox).get()).single.mutationId, 'col-10');
    await v11.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 11 database: the colleagues table is added, the outbox, own rows and the finished sync stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig11');
    final file = File('${dir.path}/app.db');
    final v11 = AppDatabase(NativeDatabase(file));
    await v11.customStatement('SELECT 1');
    await _dropV12(v11);
    await v11.customStatement(
        "INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-11', 'collection', 'create', '{}', 0)");
    await v11.customStatement("INSERT INTO promises (client_id, customer_id, promised_date, promised_amount_poisha, created_at) VALUES ('pr-1', 'c-1', '2026-11-25', 100000, 0)");
    await v11.customStatement('INSERT INTO sync_state (id, bootstrap_done) VALUES (1, 1)');
    await v11.customStatement('PRAGMA user_version = 11');
    await v11.close();

    final v12 = AppDatabase(NativeDatabase(file));
    expect(v12.schemaVersion, 31);
    expect(await v12.select(v12.colleagueActivities).get(), isEmpty);
    expect((await v12.select(v12.outbox).get()).single.mutationId, 'col-11');
    expect((await v12.select(v12.promises).get()).single.clientId, 'pr-1');
    expect((await v12.select(v12.syncMeta).get()).single.bootstrapDone, isTrue);
    await v12.close();
    await dir.delete(recursive: true);
  });
  test('migrates a phone that ran a build from the middle of schema 12: the missing columns are added, nothing is lost', () async {
    final dir = await Directory.systemTemp.createTemp('mig12');
    final file = File('${dir.path}/app.db');
    final v12 = AppDatabase(NativeDatabase(file));
    await v12.customStatement('SELECT 1');
    // That build had the colleagues table but not the later columns.
    await _dropV14(v12);
    await v12.customStatement('ALTER TABLE promises DROP COLUMN created_by_name');
    for (final c in ['previous_amount_poisha', 'voided_kind', 'voided_by_name', 'voided_reason']) {
      await v12.customStatement('ALTER TABLE collections DROP COLUMN $c');
    }
    await v12.customStatement('ALTER TABLE colleague_activities DROP COLUMN voided_kind');
    await v12.customStatement("INSERT INTO promises (client_id, customer_id, promised_date, promised_amount_poisha, created_at) VALUES ('pr-12', 'c-1', '2026-11-25', 100000, 0)");
    await v12.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('col-12', 'collection', 'create', '{}', 0)");
    await v12.customStatement('PRAGMA user_version = 12');
    await v12.close();

    final v13 = AppDatabase(NativeDatabase(file));
    expect(v13.schemaVersion, 31);
    expect((await v13.select(v13.promises).get()).single.createdByName, isNull);
    expect(await v13.select(v13.collections).get(), isEmpty);
    expect(await v13.select(v13.colleagueActivities).get(), isEmpty);
    expect((await v13.select(v13.outbox).get()).single.mutationId, 'col-12');
    await v13.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 13 database: deposit columns are added, an unsent deposit, its outbox row and the collections stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig13');
    final file = File('${dir.path}/app.db');
    final v13 = AppDatabase(NativeDatabase(file));
    await v13.customStatement('SELECT 1');
    await _dropV14(v13);
    await v13.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '

        "VALUES ('col-13', 'c-1', 'A', 'C-1', 150000, 'bkash', 'R-13', 0, 0, '2026-11-15', 'received', 'synced')");
    await v13.customStatement("INSERT INTO deposits (client_id, amount_poisha, destination, deposited_at, status, sync_state) VALUES ('dep-13', 300000, 'branch_cashier', 0, 'pending', 'queued')");
    await v13.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('dep-13', 'deposit', 'create', '{}', 0)");
    await v13.customStatement('PRAGMA user_version = 13');
    await v13.close();

    final v14 = AppDatabase(NativeDatabase(file));
    expect(v14.schemaVersion, 31);
    final c = (await v14.select(v14.collections).get()).single;
    expect([c.clientId, c.amountPoisha, c.depositId, c.depositedAt], ['col-13', 150000, null, null]);
    final d = (await v14.select(v14.deposits).get()).single;
    expect([d.clientId, d.amountPoisha, d.syncState, d.collectionCount, d.nonCashPoisha, d.nonCashCount, d.failureCode], ['dep-13', 300000, 'queued', null, null, null, null]);
    final ob = (await v14.select(v14.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['dep-13', 'pending']);
    await v14.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 14 database: the places table is added, unsent work and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig14');
    final file = File('${dir.path}/app.db');
    final v14 = AppDatabase(NativeDatabase(file));
    await v14.customStatement('SELECT 1');
    await _dropV15(v14);
    await v14.customStatement("INSERT INTO deposits (client_id, amount_poisha, destination, deposited_at, status, sync_state) VALUES ('dep-14', 300000, 'branch_cashier', 0, 'pending', 'queued')");
    await v14.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('dep-14', 'deposit', 'create', '{}', 0)");
    await v14.customStatement('PRAGMA user_version = 14');
    await v14.close();

    final v15 = AppDatabase(NativeDatabase(file));
    expect(v15.schemaVersion, 31);
    expect(await v15.select(v15.mapPlaces).get(), isEmpty);
    // the new table works: a place made offline is stored with its queued create
    await v15.into(v15.mapPlaces).insert(MapPlacesCompanion.insert(localId: 'c-1', clientId: const Value('c-1'), name: 'করিম স্টোর', icon: 'shop', lat: 22.7, lng: 90.37, createState: const Value('queued')));
    expect((await v15.select(v15.mapPlaces).get()).single.createState, 'queued');
    expect((await v15.select(v15.deposits).get()).single.syncState, 'queued');
    expect((await v15.select(v15.outbox).get()).single.mutationId, 'dep-14');
    await v15.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 15 database: activity and referrer columns are added empty, customers, payments and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig15');
    final file = File('${dir.path}/app.db');
    final v15 = AppDatabase(NativeDatabase(file));
    await v15.customStatement('SELECT 1');
    await _dropV16(v15);
    await v15.customStatement("INSERT INTO customers (server_id, code, name_bn) VALUES ('c-15', 'BRL-15', 'করিম')");
    await v15.customStatement("INSERT INTO erp_payments (erp_payment_id, customer_id, date, amount_poisha, method, source) VALUES ('e-15', 'c-15', '2026-11-03', 50000, 'cash', 'office')");
    await v15.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('m-15', 'visit', 'create', '{}', 0)");
    await v15.customStatement('PRAGMA user_version = 15');
    await v15.close();

    final v16 = AppDatabase(NativeDatabase(file));
    expect(v16.schemaVersion, 31);
    final c = (await v16.select(v16.customers).get()).single;
    expect([c.serverId, c.activityJson], ['c-15', null]);
    final p = (await v16.select(v16.erpPayments).get()).single;
    expect([p.erpPaymentId, p.referrerName], ['e-15', null]);
    expect((await v16.select(v16.outbox).get()).single.mutationId, 'm-15');
    // the new columns work
    await v16.customStatement("UPDATE erp_payments SET referrer_name = 'সালমা' WHERE erp_payment_id = 'e-15'");
    expect((await v16.select(v16.erpPayments).get()).single.referrerName, 'সালমা');
    await v16.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 16 database: photo error and promise chain columns are added, queued photos, promises and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig16');
    final file = File('${dir.path}/app.db');
    final v16 = AppDatabase(NativeDatabase(file));
    await v16.customStatement('SELECT 1');
    await _dropV17(v16);
    await v16.customStatement(
        "INSERT INTO media_queue (client_id, kind, local_path, sha256, size_bytes, captured_at, owner_entity, owner_client_id, state, attempts, next_attempt_at) VALUES ('md-16', 'selfie', '/x/md-16.jpg', 'ab', 10, 0, 'attendance_event', 'a-16', 'failed', 7, 900)");
    await v16.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('a-16', 'attendance_event', 'create', '{}', 0)");
    await v16.customStatement("INSERT INTO promises (client_id, server_id, customer_id, promised_date, promised_amount_poisha, status, created_at, sync_state) VALUES ('p-16', 'promise-p-16', 'c-16', '2026-11-20', 50000, 'broken', 0, 'synced')");
    await v16.customStatement('PRAGMA user_version = 16');
    await v16.close();

    final v17 = AppDatabase(NativeDatabase(file));
    expect(v17.schemaVersion, 31);
    final m = (await v17.select(v17.mediaQueue).get()).single;
    expect([m.clientId, m.state, m.attempts, m.lastError, m.lastAttemptAt], ['md-16', 'failed', 7, null, null]);
    expect((await v17.select(v17.outbox).get()).single.mutationId, 'a-16');
    final p = (await v17.select(v17.promises).get()).single;
    expect([p.clientId, p.status, p.followUpOf, p.attempt], ['p-16', 'broken', null, 1]);
    // the prospects table exists and works
    await v17.into(v17.prospects).insert(ProspectsCompanion.insert(clientId: 'pr-1', name: 'জামাল', createdAt: DateTime.utc(2026, 11, 23)));
    expect((await v17.select(v17.prospects).get()).single.syncState, 'queued');
    await v17.customStatement("UPDATE media_queue SET last_error = 'presign:VALIDATION_FAILED' WHERE client_id = 'md-16'");
    expect((await v17.select(v17.mediaQueue).get()).single.lastError, 'presign:VALIDATION_FAILED');
    await v17.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 17 database: the request tables are added, prospects, queued photos and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig17');
    final file = File('${dir.path}/app.db');
    final v17 = AppDatabase(NativeDatabase(file));
    await v17.customStatement('SELECT 1');
    await _dropV18(v17);
    await v17.customStatement("INSERT INTO prospects (client_id, name, phones_json, status, created_at, sync_state, edit_state) VALUES ('pr-17', 'জামাল', '[]', 'new', 0, 'queued', 'none')");
    await v17.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('pr-17', 'prospect', 'create', '{}', 0)");
    await v17.customStatement(
        "INSERT INTO media_queue (client_id, kind, local_path, sha256, size_bytes, captured_at, owner_entity, owner_client_id, state, attempts) VALUES ('md-17', 'visit_photo', '/x/md-17.jpg', 'ab', 10, 0, 'visit', 'v-17', 'pending', 0)");
    await v17.customStatement('PRAGMA user_version = 17');
    await v17.close();

    final v18 = AppDatabase(NativeDatabase(file));
    expect(v18.schemaVersion, 31);
    expect((await v18.select(v18.prospects).get()).single.syncState, 'queued');
    expect((await v18.select(v18.outbox).get()).single.mutationId, 'pr-17');
    expect((await v18.select(v18.mediaQueue).get()).single.state, 'pending');
    // the request tables exist and work
    await v18.into(v18.staffRequests).insert(StaffRequestsCompanion.insert(clientId: 'rq-1', type: 'report', title: 'দোকান বন্ধ', createdAt: DateTime.utc(2026, 11, 24)));
    final r = (await v18.select(v18.staffRequests).get()).single;
    expect([r.priority, r.status, r.syncState, r.eventsJson], ['normal', 'open', 'queued', '[]']);
    await v18.into(v18.requestComments).insert(RequestCommentsCompanion.insert(clientId: 'cm-1', requestClientId: 'rq-1', body: 'আজও বন্ধ', createdAt: DateTime.utc(2026, 11, 24)));
    expect((await v18.select(v18.requestComments).get()).single.syncState, 'queued');
    final idx = await v18.customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_staff_requests_created'").get();
    expect(idx, hasLength(1));
    await v18.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 18 database: search_text is rebuilt with invoice numbers, nothing unsynced moves', () async {
    final dir = await Directory.systemTemp.createTemp('mig18');
    final file = File('${dir.path}/app.db');
    final v18 = AppDatabase(NativeDatabase(file));
    await v18.customStatement('SELECT 1');
    await _dropV21(v18);
    // a row indexed by 0.x: no invoice numbers, no space-free line
    await v18.customStatement(
        'INSERT INTO customers (server_id, code, name_bn, name_en, phones_json, address, search_text, pending_field_poisha) '
        "VALUES ('c-18', 'C-18', 'রহিম মিয়া', 'Rahim Mia', '[\"01712345678\",{\"n\":\"01811000000\",\"s\":\"f\",\"p\":true}]', 'Kazi Para', 'রহিম মিয়া rahim mia c18 01712345678 kazi para', 5000)");
    for (final (id, no, status) in [('p-a', 'S-24052', 'active'), ('p-b', 'CR-1001', 'closed'), ('p-c', null, 'active')]) {
      await v18.customStatement(
          'INSERT INTO plans (erp_plan_id, customer_id, product, start_date, final_due_date, installment_count, total_payable_poisha, paid_poisha, outstanding_poisha, status, invoice_no) '
          "VALUES (?, 'c-18', 'TV', '2026-01-01', '2026-12-01', 12, 1000, 0, 1000, ?, ?)",
          [id, status, no]);
    }
    await v18.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('ph-18', 'customer_phone', 'create', '{}', 0)");
    await v18.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-18', 'c-18', 'রহিম মিয়া', 'C-18', 5000, 'cash', 'R-18', 0, 0, '2026-11-26', 'pending', 'queued')");
    await v18.customStatement('PRAGMA user_version = 18');
    await v18.close();

    final v19 = AppDatabase(NativeDatabase(file));
    expect(v19.schemaVersion, 31);
    final c = (await v19.select(v19.customers).get()).single;
    expect(c.searchText, 'রহিম মিয়া rahim mia c18 01712345678 01811000000 kazi para s24052 cr1001\n'
        'রহিমমিয়াrahimmiac180171234567801811000000kaziparas24052cr1001');
    expect(c.pendingFieldPoisha, 5000);
    expect(c.phonesJson, contains('"p":true'));
    expect((await v19.select(v19.outbox).get()).single.mutationId, 'ph-18');
    final col = (await v19.select(v19.collections).get()).single;
    expect([col.clientId, col.status, col.syncState], ['col-18', 'pending', 'queued']);
    expect(await v19.select(v19.plans).get(), hasLength(3));
    await v19.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 19 database: tag_reason_code is added; my own tags get their code, nothing unsynced moves', () async {
    final dir = await Directory.systemTemp.createTemp('mig19');
    final file = File('${dir.path}/app.db');
    final v19 = AppDatabase(NativeDatabase(file));
    await v19.customStatement('SELECT 1');
    await _dropV21(v19);
    await v19.customStatement('ALTER TABLE customers DROP COLUMN tag_reason_code');
    Future<void> customer(String id, String state, String? reasonJson) => v19.customStatement(
        "INSERT INTO customers (server_id, code, name_bn, tag_state, tag_severity, tag_reason, pending_field_poisha) VALUES (?, ?, 'রহিম মিয়া', ?, 'bad', ?, 700)", [id, id, state, reasonJson]);
    Future<void> event(String id, String customerId, String code, String reason, int at, {String next = '{"state":"tagged","severity":"bad"}'}) => v19.customStatement(
        "INSERT INTO tag_events (client_id, customer_id, previous_json, next_json, reason_code, reason, at) VALUES (?, ?, '{\"state\":\"none\"}', ?, ?, ?, ?)", [id, customerId, next, code, reason, at]);
    // mine, still waiting for review: the newest of my tag events names the reason
    await customer('c-mine', 'tagged', '{"reason":"বাড়ি ছেড়ে চলে গেছেন","setBy":"আমি","pendingReview":true}');
    await event('e-old', 'c-mine', 'refused_to_pay', 'আগের কারণ লিখেছিলাম', 10);
    await event('e-new', 'c-mine', 'absconded', 'বাড়ি ছেড়ে চলে গেছেন', 20);
    // mine, approved by the office: same reason text
    await customer('c-approved', 'tagged', '{"reason":"বারবার বলার পরও দেননি","setBy":"রাকিব হাসান"}');
    await event('e-app', 'c-approved', 'refused_to_pay', 'বারবার বলার পরও দেননি', 30);
    // tagged by the office for another reason than the one I once gave: not known
    await customer('c-office', 'tagged', '{"reason":"অফিস থেকে চিহ্নিত","setBy":"ম্যানেজার"}');
    await event('e-off', 'c-office', 'fraud_suspected', 'আমার পুরোনো কারণ', 40);
    // my newest event removed the tag, the older one set it; the row is tagged again by someone else
    await customer('c-untagged', 'none', null);
    await event('e-un', 'c-untagged', 'absconded', 'আর চিহ্নিত নন, ভুল ছিল', 50);
    await v19.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at) VALUES ('e-new', 'tag', 'create', '{}', 0)");
    await v19.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-19', 'c-mine', 'রহিম মিয়া', 'C-19', 700, 'cash', 'R-19', 0, 0, '2026-11-26', 'pending', 'queued')");
    await v19.customStatement('PRAGMA user_version = 19');
    await v19.close();

    final v20 = AppDatabase(NativeDatabase(file));
    expect(v20.schemaVersion, 31);
    final rows = {for (final c in await v20.select(v20.customers).get()) c.serverId: c};
    expect(rows['c-mine']!.tagReasonCode, 'absconded');
    expect(rows['c-approved']!.tagReasonCode, 'refused_to_pay');
    expect(rows['c-office']!.tagReasonCode, isNull);
    expect(rows['c-untagged']!.tagReasonCode, isNull);
    // nothing else on the rows moved
    expect(rows['c-mine']!.tagState, 'tagged');
    expect(rows['c-mine']!.tagReason, contains('pendingReview'));
    expect(rows.values.map((c) => c.pendingFieldPoisha).toSet(), {700});
    expect(await v20.select(v20.tagEvents).get(), hasLength(5));
    final ob = (await v20.select(v20.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['e-new', 'pending']);
    final col = (await v20.select(v20.collections).get()).single;
    expect([col.clientId, col.status, col.syncState], ['col-19', 'pending', 'queued']);
    await v20.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 20 database: returned invoices table and columns with 0 / false / [], nothing unsynced moves', () async {
    final dir = await Directory.systemTemp.createTemp('mig20');
    final file = File('${dir.path}/app.db');
    final v20 = AppDatabase(NativeDatabase(file));
    await v20.customStatement('SELECT 1');
    await _dropV21(v20);
    await v20.customStatement(
        "INSERT INTO customers (server_id, code, name_bn, total_outstanding_poisha, pending_field_poisha, search_text) VALUES ('c-20', 'C-20', 'রহিম মিয়া', 120000, 5000, 'রহিম মিয়া c20 s24052')");
    await v20.customStatement(
        'INSERT INTO plans (erp_plan_id, customer_id, product, start_date, final_due_date, installment_count, total_payable_poisha, paid_poisha, outstanding_poisha, status, invoice_no) '
        "VALUES ('p-20', 'c-20', 'TV', '2026-01-01', '2026-12-01', 12, 1000, 0, 1000, 'active', 'S-24052')");
    await v20.customStatement("INSERT INTO erp_payments (erp_payment_id, customer_id, plan_id, date, amount_poisha, method, source) VALUES ('x-20', 'c-20', 'p-20', '2026-11-20', 500, 'cash', 'office')");
    await v20.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('col-20', 'collection', 'create', '{}', 0, 'failed')");
    await v20.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, erp_plan_id, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-20', 'c-20', 'রহিম মিয়া', 'C-20', 'p-20', 5000, 'cash', 'R-20', 0, 0, '2026-11-26', 'pending', 'queued')");
    await v20.customStatement('PRAGMA user_version = 20');
    await v20.close();

    final v21 = AppDatabase(NativeDatabase(file));
    expect(v21.schemaVersion, 31);
    final c = (await v21.select(v21.customers).get()).single;
    expect([c.returnedInvoiceCount, c.onlyReturned], [0, false]);
    expect([c.totalOutstandingPoisha, c.pendingFieldPoisha, c.searchText], [120000, 5000, 'রহিম মিয়া c20 s24052']);
    expect((await v21.select(v21.erpPayments).get()).single.returned, isFalse);
    expect(await v21.select(v21.returnedPlans).get(), isEmpty);
    expect((await v21.select(v21.plans).get()).single.erpPlanId, 'p-20');
    final idx = await v21.customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_returned_plans_customer'").get();
    expect(idx, hasLength(1));
    // A returned plan stored after the upgrade gets the empty payments list by default.
    await v21.into(v21.returnedPlans).insert(ReturnedPlansCompanion.insert(erpPlanId: 'r-21', customerId: 'c-20'));
    final r = (await v21.select(v21.returnedPlans).get()).single;
    expect([r.paymentsJson, r.status, r.paidPoisha], ['[]', 'closed', 0]);
    final ob = (await v21.select(v21.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['col-20', 'failed']);
    final col = (await v21.select(v21.collections).get()).single;
    expect([col.clientId, col.status, col.syncState, col.erpPlanId], ['col-20', 'pending', 'queued', 'p-20']);
    await v21.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 21 database: promise cycle columns are none / empty, customers, promises and unsent work stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig21');
    final file = File('${dir.path}/app.db');
    final v21 = AppDatabase(NativeDatabase(file));
    await v21.customStatement('SELECT 1');
    await _dropV22(v21);
    await v21.customStatement(
        'INSERT INTO customers (server_id, code, name_bn, total_outstanding_poisha, pending_field_poisha, open_promise_id, open_promise_date, open_promise_poisha, returned_invoice_count) '
        "VALUES ('c-21', 'C-21', 'করিম উদ্দিন', 90000, 3000, 'pr-21', '2026-11-29', 50000, 1)");
    await v21.customStatement(
        "INSERT INTO promises (client_id, customer_id, promised_date, promised_amount_poisha, status, created_at, sync_state) VALUES ('pr-21', 'c-21', '2026-11-29', 50000, 'broken', 0, 'synced')");
    await v21.customStatement(
        "INSERT INTO promises (client_id, customer_id, promised_date, promised_amount_poisha, status, created_at, sync_state, follow_up_of, attempt) VALUES ('pr-22', 'c-21', '2026-12-02', 40000, 'open', 1, 'queued', 'pr-21', 2)");
    await v21.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('pr-22', 'promise', 'create', '{}', 1, 'pending')");
    await v21.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-21', 'c-21', 'করিম উদ্দিন', 'C-21', 3000, 'cash', 'R-21', 0, 0, '2026-11-30', 'pending', 'failed')");
    await v21.customStatement('PRAGMA user_version = 21');
    await v21.close();

    final v22 = AppDatabase(NativeDatabase(file));
    expect(v22.schemaVersion, 31);
    final c = (await v22.select(v22.customers).get()).single;
    expect([c.promiseState, c.promiseCycleJson], ['none', null]);
    expect([c.totalOutstandingPoisha, c.pendingFieldPoisha, c.openPromiseId, c.openPromiseDate, c.returnedInvoiceCount], [90000, 3000, 'pr-21', '2026-11-29', 1]);
    final idx = await v22.customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_customers_promise_state'").get();
    expect(idx, hasLength(1));
    final ps = await (v22.select(v22.promises)..orderBy([(t) => OrderingTerm.asc(t.clientId)])).get();
    expect([for (final p in ps) '${p.clientId}:${p.status}:${p.syncState}:${p.attempt}'], ['pr-21:broken:synced:1', 'pr-22:open:queued:2']);
    final ob = (await v22.select(v22.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['pr-22', 'pending']);
    final col = (await v22.select(v22.collections).get()).single;
    expect([col.clientId, col.syncState], ['col-21', 'failed']);
    await v22.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 22 database: late kind (null) and half day (false) are added, events and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig22');
    final file = File('${dir.path}/app.db');
    final v22 = AppDatabase(NativeDatabase(file));
    await v22.customStatement('SELECT 1');
    await _dropV23(v22);
    await v22.customStatement("INSERT INTO attendance_day (business_date, status, late_min) VALUES ('2026-11-29', 'off_duty', 130)");
    await v22.customStatement("INSERT INTO attendance_events (client_id, type, at, device_time, business_date) VALUES ('ev-22', 'work_in', 0, 0, '2026-11-30')");
    await v22.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('ev-22', 'attendance_event', 'create', '{}', 0, 'failed')");
    await v22.customStatement('PRAGMA user_version = 22');
    await v22.close();

    final v23 = AppDatabase(NativeDatabase(file));
    expect(v23.schemaVersion, 31);
    final day = (await v23.select(v23.attendanceDays).get()).single;
    expect([day.businessDate, day.lateMin, day.lateKind, day.halfDay], ['2026-11-29', 130, null, false]);
    final ev = (await v23.select(v23.attendanceEvents).get()).single;
    expect([ev.clientId, ev.syncState], ['ev-22', 'queued']);
    final ob = (await v23.select(v23.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['ev-22', 'failed']);
    await v23.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 23 database: counted present and the admin override (null) are added, events and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig23');
    final file = File('${dir.path}/app.db');
    final v23 = AppDatabase(NativeDatabase(file));
    await v23.customStatement('SELECT 1');
    await _dropV24(v23);
    await v23.customStatement("INSERT INTO attendance_day (business_date, status, late_min, late_kind, half_day) VALUES ('2026-12-01', 'off_duty', 130, 'big', 1)");
    await v23.customStatement("INSERT INTO attendance_events (client_id, type, at, device_time, business_date) VALUES ('ev-23', 'work_in', 0, 0, '2026-12-02')");
    await v23.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('ev-23', 'attendance_event', 'create', '{}', 0, 'pending')");
    await v23.customStatement('PRAGMA user_version = 23');
    await v23.close();

    final v24 = AppDatabase(NativeDatabase(file));
    expect(v24.schemaVersion, 31);
    final day = (await v24.select(v24.attendanceDays).get()).single;
    expect([day.businessDate, day.lateKind, day.halfDay, day.countedPresent, day.overrideJson], ['2026-12-01', 'big', true, null, null]);
    final ev = (await v24.select(v24.attendanceEvents).get()).single;
    expect([ev.clientId, ev.syncState], ['ev-23', 'queued']);
    final ob = (await v24.select(v24.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['ev-23', 'pending']);
    await v24.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 24 database: the admin cache table is added empty, days, events and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig24');
    final file = File('${dir.path}/app.db');
    final v24 = AppDatabase(NativeDatabase(file));
    await v24.customStatement('SELECT 1');
    await _dropV25(v24);
    await v24.customStatement("INSERT INTO attendance_day (business_date, status, late_min, late_kind, half_day) VALUES ('2026-12-02', 'off_duty', 0, 'none', 0)");
    await v24.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('m-24', 'visit', 'create', '{}', 0, 'pending')");
    await v24.customStatement('PRAGMA user_version = 24');
    await v24.close();

    final v25 = AppDatabase(NativeDatabase(file));
    expect(v25.schemaVersion, 31);
    expect(await v25.select(v25.adminCache).get(), isEmpty);
    await v25.adminCachePut('u-1', 'dashboard.null', '{"a":1}', DateTime.utc(2026, 12, 3));
    expect((await v25.adminCacheGet('u-1', 'dashboard.null'))!.json, '{"a":1}');
    expect(await v25.adminCacheGet('u-2', 'dashboard.null'), isNull, reason: 'one user never reads another one\'s cache');
    expect((await v25.select(v25.attendanceDays).get()).single.businessDate, '2026-12-02');
    final ob = (await v25.select(v25.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['m-24', 'pending']);
    await v25.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 25 database: the secondary address columns and admin_cache.etag are added, customers, the cache and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig25');
    final file = File('${dir.path}/app.db');
    final v25 = AppDatabase(NativeDatabase(file));
    await v25.customStatement('SELECT 1');
    await _dropV26(v25);
    await v25.customStatement("INSERT INTO customers (server_id, code, name_bn, address, search_text) VALUES ('c-25', 'C-25', 'করিম', 'ERP ঠিকানা', 'karim')");
    await v25.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('ph-25', 'customer_phone', 'create', '{\"customerId\":\"c-25\"}', 0, 'failed')");
    await v25.customStatement("INSERT INTO admin_cache (user_id, key, json, fetched_at) VALUES ('u-1', 'summary', '{\"a\":1}', 0)");
    await v25.customStatement('PRAGMA user_version = 25');
    await v25.close();

    final v26 = AppDatabase(NativeDatabase(file));
    expect(v26.schemaVersion, 31);
    final c = (await v26.select(v26.customers).get()).single;
    expect([c.serverId, c.address, c.searchText, c.secondaryAddressJson, c.secondaryAddressPendingJson], ['c-25', 'ERP ঠিকানা', 'karim', null, null]);
    final ob = (await v26.select(v26.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['ph-25', 'failed']);
    final cached = (await v26.adminCacheGet('u-1', 'summary'))!;
    expect([cached.json, cached.etag], ['{"a":1}', null]);
    await v26.adminCachePut('u-1', 'summary', '{"a":2}', DateTime.utc(2026, 12, 3), etag: 'W/"7"');
    expect((await v26.adminCacheGet('u-1', 'summary'))!.etag, 'W/"7"', reason: 'a phone at 25 can store ETags now');
    await v26.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 26 database: receipt invoice columns are added empty, unsent collections and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig26');
    final file = File('${dir.path}/app.db');
    final v26 = AppDatabase(NativeDatabase(file));
    await v26.customStatement('SELECT 1');
    await _dropV27(v26);
    await v26.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, erp_plan_id, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-26', 'c-26', 'রহিম মিয়া', 'C-26', 'p-26', 5000, 'cash', 'R-26', 0, 0, '2026-12-09', 'queued', 'queued')");
    await v26.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('col-26', 'collection', 'create', '{}', 0, 'failed')");
    await v26.customStatement('PRAGMA user_version = 26');
    await v26.close();

    final v27 = AppDatabase(NativeDatabase(file));
    expect(v27.schemaVersion, 31);
    final c = (await v27.select(v27.collections).get()).single;
    expect([c.clientId, c.amountPoisha, c.status, c.planInvoiceNo, c.planTotalPoisha, c.planDueBeforePoisha], ['col-26', 5000, 'queued', null, null, null]);
    final ob = (await v27.select(v27.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['col-26', 'failed']);
    await v27.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 27 database: the customer-id indexes are added and used, invoices and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig27');
    final file = File('${dir.path}/app.db');
    final v27 = AppDatabase(NativeDatabase(file));
    await v27.customStatement('SELECT 1');
    await _dropV28(v27);
    await v27.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('col-27', 'collection', 'create', '{}', 0, 'pending')");
    await v27.customStatement('PRAGMA user_version = 27');
    await v27.close();

    final v28 = AppDatabase(NativeDatabase(file));
    expect(v28.schemaVersion, 31);
    final names = [for (final r in await v28.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get()) r.read<String>('name')];
    expect(names, containsAll(['idx_plans_customer', 'idx_erp_payments_customer']));
    // The list's per-customer sub-select reads through the index, not the whole table.
    final plan = await v28.customSelect("EXPLAIN QUERY PLAN SELECT COUNT(*) FROM plans p WHERE p.customer_id = 'c-1' AND p.kind = 'installment'").get();
    expect(plan.map((r) => r.read<String>('detail')).join(' '), contains('idx_plans_customer'));
    final ob = (await v28.select(v28.outbox).get()).single;
    expect([ob.mutationId, ob.state], ['col-27', 'pending']);
    await v28.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 28 database: the not-counted columns are added empty, collections and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig28');
    final file = File('${dir.path}/app.db');
    final v28 = AppDatabase(NativeDatabase(file));
    await v28.customStatement('SELECT 1');
    await _dropV29(v28);
    await v28.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, erp_plan_id, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-28', 'c-28', 'রহিম মিয়া', 'C-28', 'p-28', 7000, 'cash', 'R-28', 0, 0, '2026-12-12', 'posted', 'synced')");
    await v28.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('m-28', 'collection', 'create', '{}', 0, 'pending')");
    await v28.customStatement('PRAGMA user_version = 28');
    await v28.close();

    final v29 = AppDatabase(NativeDatabase(file));
    expect(v29.schemaVersion, 31);
    final c = (await v29.select(v29.collections).get()).single;
    expect([c.clientId, c.amountPoisha, c.status, c.notCountedReason, c.erpReversedAt], ['col-28', 7000, 'posted', null, null]);
    expect((await v29.select(v29.outbox).get()).single.state, 'pending');
    await v29.close();
    await dir.delete(recursive: true);
  });
  test('migrates a schema 29 database: pinCheck columns are added empty, an unsent visit, collections and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig29');
    final file = File('${dir.path}/app.db');
    final v29 = AppDatabase(NativeDatabase(file));
    await v29.customStatement('SELECT 1');
    await _dropV30(v29);
    await v29.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, erp_plan_id, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-29', 'c-29', 'রহিম মিয়া', 'C-29', 'p-29', 9000, 'cash', 'R-29', 0, 0, '2026-12-13', 'received', 'queued')");
    await v29.customStatement(
        "INSERT INTO visits (client_id, customer_id, check_in_at, outcome, lat, lng, accuracy_m, distance_to_pin_m, sync_state) VALUES ('vi-29', 'c-29', 0, 'not_home', 22.7, 90.35, 900, 40, 'queued')");
    await v29.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('vi-29', 'visit', 'create', '{}', 0, 'pending')");
    await v29.customStatement('PRAGMA user_version = 29');
    await v29.close();

    final v30 = AppDatabase(NativeDatabase(file));
    expect(v30.schemaVersion, 31);
    final c = (await v30.select(v30.collections).get()).single;
    expect([c.clientId, c.amountPoisha, c.syncState, c.pinCheck], ['col-29', 9000, 'queued', null]);
    final v = (await v30.select(v30.visits).get()).single;
    expect([v.clientId, v.accuracyM, v.distanceToPinM, v.syncState, v.pinCheck], ['vi-29', 900.0, 40, 'queued', null]);
    expect((await v30.select(v30.outbox).get()).single.state, 'pending');
    await v30.close();
    await dir.delete(recursive: true);
  });

  test('migrates a schema 30 database: the conflict hint columns are added empty; a conflict and the outbox stay', () async {
    final dir = await Directory.systemTemp.createTemp('mig30');
    final file = File('${dir.path}/app.db');
    final v30 = AppDatabase(NativeDatabase(file));
    await v30.customStatement('SELECT 1');
    await _dropV31(v30);
    await v30.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, erp_plan_id, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state, conflict_code) '
        "VALUES ('col-30', 'c-30', 'রহিম মিয়া', 'C-30', 'p-30', 9000, 'cash', 'R-30', 0, 0, '2026-12-14', 'conflict', 'synced', 'PLAN_CLOSED')");
    await v30.customStatement(
        'INSERT INTO collections (client_id, customer_id, customer_name, customer_code, erp_plan_id, amount_poisha, method, receipt_no, recorded_at, device_time, business_date, status, sync_state) '
        "VALUES ('col-30b', 'c-30', 'রহিম মিয়া', 'C-30', 'p-30', 5000, 'cash', 'R-30b', 0, 0, '2026-12-14', 'received', 'queued')");
    await v30.customStatement("INSERT INTO outbox (mutation_id, entity, op, payload_json, created_at, state) VALUES ('col-30b', 'collection', 'create', '{}', 0, 'pending')");
    await v30.customStatement('PRAGMA user_version = 30');
    await v30.close();

    final v31 = AppDatabase(NativeDatabase(file));
    expect(v31.schemaVersion, 31);
    final rows = {for (final c in await v31.select(v31.collections).get()) c.clientId: c};
    expect([rows['col-30']!.status, rows['col-30']!.conflictCode, rows['col-30']!.conflictHint, rows['col-30']!.conflictNotifiedAt], ['conflict', 'PLAN_CLOSED', null, null]);
    expect([rows['col-30b']!.amountPoisha, rows['col-30b']!.syncState], [5000, 'queued']);
    expect((await v31.select(v31.outbox).get()).single.state, 'pending');
    await v31.close();
    await dir.delete(recursive: true);
  });
}

/// What schema 22 (contract 1.54.0, FR-M-086) added: the customer's promise cycle and its state index. Every older
/// file lacks them.
Future<void> _dropV22(AppDatabase db) async {
  await _dropV23(db);
  await db.customStatement('DROP INDEX IF EXISTS idx_customers_promise_state');
  await db.customStatement('ALTER TABLE customers DROP COLUMN promise_cycle_json');
  await db.customStatement('ALTER TABLE customers DROP COLUMN promise_state');
}

/// What schema 21 (contract 1.53.0, FR-M-085) added: the returned invoices table, the customer's returned counts
/// and the returned mark of a payment. Every older file lacks them.
Future<void> _dropV21(AppDatabase db) async {
  await _dropV22(db);
  await db.customStatement('DROP INDEX IF EXISTS idx_returned_plans_customer');
  await db.customStatement('DROP TABLE returned_plans');
  await db.customStatement('ALTER TABLE customers DROP COLUMN returned_invoice_count');
  await db.customStatement('ALTER TABLE customers DROP COLUMN only_returned');
  await db.customStatement('ALTER TABLE erp_payments DROP COLUMN returned');
}

/// What schema 18 (FR-M-075, contract 1.48.0) added: staff requests and my comments on them.
Future<void> _dropV18(AppDatabase db) async {
  await _dropV21(db);
  await db.customStatement('DROP INDEX IF EXISTS idx_staff_requests_created');
  await db.customStatement('DROP TABLE staff_requests');
  await db.customStatement('DROP TABLE request_comments');
}

/// What schema 17 (FR-M-069, FR-M-072) added: why a photo upload failed and when it was last tried; the promise
/// follow-up chain; the prospects table.
Future<void> _dropV17(AppDatabase db) async {
  await _dropV18(db);
  await db.customStatement('ALTER TABLE media_queue DROP COLUMN last_error');
  await db.customStatement('ALTER TABLE media_queue DROP COLUMN last_attempt_at');
  await db.customStatement('ALTER TABLE promises DROP COLUMN follow_up_of');
  await db.customStatement('ALTER TABLE promises DROP COLUMN follow_up_id');
  await db.customStatement('ALTER TABLE promises DROP COLUMN attempt');
  await db.customStatement('DROP TABLE prospects');
}

/// What schema 16 (contract 1.44.0, FR-M-068) added: the server's month activity and the payment referrer.
Future<void> _dropV16(AppDatabase db) async {
  await _dropV17(db);
  await db.customStatement('ALTER TABLE customers DROP COLUMN activity_json');
  await db.customStatement('ALTER TABLE erp_payments DROP COLUMN referrer_name');
}

/// What schema 15 (contract 1.38.0, FR-PLC-001) added: the map places table. A file older than 15 has nothing of 16.
Future<void> _dropV15(AppDatabase db) async {
  await _dropV16(db);
  await db.customStatement('DROP TABLE map_places');
}

/// What schema 14 (contract 1.35.0, FR-M-059) added: the deposit that handed a collection in, and
/// what a deposit took besides cash.
Future<void> _dropV14(AppDatabase db) async {
  await _dropV16(db);
  for (final c in ['deposit_id', 'deposited_at']) {
    await db.customStatement('ALTER TABLE collections DROP COLUMN $c');
  }
  for (final c in ['collection_count', 'non_cash_poisha', 'non_cash_count', 'failure_code']) {
    await db.customStatement('ALTER TABLE deposits DROP COLUMN $c');
  }
}

/// What schema 12 (contract 1.31.0) added: colleagues' visits, promises and collections.
/// A file older than 12 has nothing of 14 either.
Future<void> _dropV12(AppDatabase db) async {
  await _dropV14(db);
  await db.customStatement('DROP TABLE colleague_activities');
  await db.customStatement('ALTER TABLE promises DROP COLUMN created_by_name');
  for (final c in ['previous_amount_poisha', 'voided_kind', 'voided_by_name', 'voided_reason']) {
    await db.customStatement('ALTER TABLE collections DROP COLUMN $c');
  }
}

/// What schema 11 (contract 1.14.0 fields) added: the ERP's paid-on, days late, missed and payments per line.
Future<void> _dropV11(AppDatabase db) async {
  for (final c in ['paid_on', 'days_late', 'missed', 'payments_json']) {
    await db.customStatement('ALTER TABLE schedule_lines DROP COLUMN $c');
  }
}

/// What schema 9 (0.12.0, contract 1.20.0) added: the tasks table.
Future<void> _dropV9(AppDatabase db) => db.customStatement('DROP TABLE tasks');

/// What schema 10 (0.13.x, contract 1.25.0) added: the server's overtime and over-break minutes on a day.
Future<void> _dropV10(AppDatabase db) async {
  for (final c in ['overtime_min', 'over_break_min']) {
    await db.customStatement('ALTER TABLE attendance_day DROP COLUMN $c');
  }
}

/// What schema 7 (0.10.0, contract 1.13.0) added: the real ERP shape on the cached tables.
Future<void> _dropV7(AppDatabase db) async {
  for (final c in ['detailed_address', 'directions', 'erp_risk_json']) {
    await db.customStatement('ALTER TABLE customers DROP COLUMN $c');
  }
  for (final c in ['kind', 'invoice_no', 'sale_date', 'frequency', 'custom_days', 'items_json', 'guarantor_json', 'written_off_poisha']) {
    await db.customStatement('ALTER TABLE plans DROP COLUMN $c');
  }
  for (final c in ['late_fee_poisha', 'rolled']) {
    await db.customStatement('ALTER TABLE schedule_lines DROP COLUMN $c');
  }
  for (final c in ['method_label', 'collector_name', 'advance', 'discount_poisha']) {
    await db.customStatement('ALTER TABLE erp_payments DROP COLUMN $c');
  }
}

/// What schema 8 (0.11.0, contract 1.19.0) added: a customer's branch and assignee name.
Future<void> _dropV8(AppDatabase db) async {
  for (final c in ['branch_id', 'branch_code', 'branch_name_bn', 'branch_name_en', 'assignee_name']) {
    await db.customStatement('ALTER TABLE customers DROP COLUMN $c');
  }
}

/// What schema 23 (contract 1.55.0, FR-ATT-015, FR-M-087) added: the late kind and the half day of a day.
Future<void> _dropV23(AppDatabase db) async {
  await _dropV24(db);
  await db.customStatement('ALTER TABLE attendance_day DROP COLUMN late_kind');
  await db.customStatement('ALTER TABLE attendance_day DROP COLUMN half_day');
}

/// What schema 24 (contract 1.60.0, FR-M-093) added: the present days a day counts and the admin's override.
Future<void> _dropV24(AppDatabase db) async {
  await _dropV25(db);
  await db.customStatement('ALTER TABLE attendance_day DROP COLUMN counted_present');
  await db.customStatement('ALTER TABLE attendance_day DROP COLUMN override_json');
}

/// What schema 25 (FR-M-098 amended 2026-12-03) added: the admin screens' cache. Every older file lacks it.
Future<void> _dropV25(AppDatabase db) async {
  await _dropV26(db);
  await db.customStatement('DROP TABLE admin_cache');
}

/// What schema 26 (contract 1.65.0, FR-M-101) added: the customer's secondary address and its open request.
Future<void> _dropV26(AppDatabase db) async {
  await _dropV27(db);
  await db.customStatement('ALTER TABLE customers DROP COLUMN secondary_address_json');
  await db.customStatement('ALTER TABLE customers DROP COLUMN secondary_address_pending_json');
  // Schema 25 as released (#85) made `admin_cache` without `etag`; #91 added it to the table later.
  if ((await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'admin_cache'").get()).isNotEmpty) {
    await db.customStatement('ALTER TABLE admin_cache DROP COLUMN etag');
  }
}

/// What schema 27 (FR-M-105) added: a collection's invoice lines for the receipt.
Future<void> _dropV27(AppDatabase db) async {
  await _dropV28(db);
  for (final c in ['plan_invoice_no', 'plan_total_poisha', 'plan_due_before_poisha']) {
    await db.customStatement('ALTER TABLE collections DROP COLUMN $c');
  }
}

/// What schema 28 (FR-M-115) added: the customer-id indexes of invoices and ERP payments.
Future<void> _dropV28(AppDatabase db) async {
  await _dropV29(db);
  await db.customStatement('DROP INDEX IF EXISTS idx_plans_customer');
  await db.customStatement('DROP INDEX IF EXISTS idx_erp_payments_customer');
}

/// What schema 29 (contract 1.82.0, FR-M-116) added: why a collection no longer counts and when the ERP removed it.
Future<void> _dropV29(AppDatabase db) async {
  await _dropV30(db);
  for (final c in ['not_counted_reason', 'erp_reversed_at']) {
    await db.customStatement('ALTER TABLE collections DROP COLUMN $c');
  }
}

/// What schema 30 (contract 1.96.0, FR-M-143) added: the server's `pinCheck` of a visit and of a collection.
Future<void> _dropV30(AppDatabase db) async {
  await _dropV31(db);
  await db.customStatement('ALTER TABLE visits DROP COLUMN pin_check');
  await db.customStatement('ALTER TABLE collections DROP COLUMN pin_check');
}

/// What schema 31 (contract 1.100.0, FR-M-148) added: a conflict's resolution hint and when the office was alerted.
Future<void> _dropV31(AppDatabase db) async {
  await db.customStatement('ALTER TABLE collections DROP COLUMN conflict_hint');
  await db.customStatement('ALTER TABLE collections DROP COLUMN conflict_notified_at');
}

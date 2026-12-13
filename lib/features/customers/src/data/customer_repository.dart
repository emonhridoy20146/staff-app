import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/api/api_models.dart';
import '../../../../core/db/app_database.dart';
import '../../../../core/sync/sync_handlers.dart';
import '../../../../core/text/search_text.dart';
import '../new_assignments.dart' show noteAssignment;
import '../domain/customer.dart';
import '../domain/month_people.dart';
import '../domain/phones.dart';
import '../domain/promise_cycle.dart';
import '../domain/returned_plan.dart';
import '../domain/secondary_address.dart';
import '../domain/schedule.dart';
import '../domain/work_marks.dart';

/// Pull handler for `customer` changes. Payload = contract `CustomerDetail`.
///
/// Embedded `recentNotes` and `openPromise` are forwarded to the `note` /
/// `promise` handlers of their own features through the registry, so this
/// feature never writes another feature's tables.
class CustomerPullHandler implements PullHandler, SnapshotSweepable {
  CustomerPullHandler(this._registry);
  final SyncHandlerRegistry Function() _registry;

  @override
  String get entity => 'customer';

  @override
  Future<void> upsert(AppDatabase db, String id, Json d) async {
    final name = I18nText.fromJson(d['name']);
    final loc = (d['location'] as Json?) ?? const {};
    final tag = (d['tag'] as Json?) ?? const {};
    final promise = d['openPromise'] as Json?;
    final branch = (d['branch'] as Json?) ?? const {};
    final branchName = branch['name'] == null ? null : I18nText.fromJson(branch['name']);
    final assignee = d['assignee'] as Json?;
    final badges = ((d['badges'] as List?) ?? const []).cast<String>();

    // Keep locally-recorded pending amounts until the server confirms them.
    final existing = await (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingleOrNull();
    // 1.23.0 (FR-M-037): ERP numbers and added ones; a number typed on this phone and not yet sent stays in the list.
    final phoneList = keepPending(phonesFromServer(d), existing == null ? const [] : decodePhones(existing.phonesJson));
    final phones = [for (final p in phoneList) p.number];
    // FR-CUS-024, FR-M-085 (1.53.0, ADR-M46): the returned invoices come back in `returnedPlans`, to store apart
    // (table `returned_plans`) and never count. Present = replace the stored list; an older server omits it and
    // the stored ones stay.
    final returnedPlans = d['returnedPlans'] is List ? (d['returnedPlans'] as List).whereType<Json>().where((p) => p['erpPlanId'] is String).toList() : null;
    final returnedNow = {for (final p in returnedPlans ?? const <Json>[]) p['erpPlanId'] as String};
    // FR-CUS-023, FR-M-080 (1.50.0, ADR-M43): `returnedPlanIds` lists invoices that must not be counted plans. Since
    // 1.53.0 this applies to the counted `plans` table only (a returned invoice is never there); it runs before
    // the returned plans are stored and never touches them. Its presence marks a ≥1.50 server, whose `plans` is
    // the complete list, so `plans: []` clears them. An older server omits the key: a payload with no plans
    // (missing or empty) keeps ours.
    final returned = {...((d['returnedPlanIds'] as List?) ?? const []).whereType<String>(), ...returnedNow};
    final payloadPlans = [
      for (final p in ((d['plans'] as List?) ?? const []).cast<Json>())
        if (!returned.contains(p['erpPlanId'])) p,
    ];
    final replacePlans = d.containsKey('returnedPlanIds') || returnedPlans != null ? d['plans'] is List : payloadPlans.isNotEmpty;
    final storedPlans = await (db.select(db.plans)..where((t) => t.customerId.equals(id))).get();
    final storedReturned = returnedPlans != null ? const <ReturnedPlanRow>[] : await (db.select(db.returnedPlans)..where((t) => t.customerId.equals(id))).get();
    // FR-M-076: every invoice number of the customer's plans (all kinds, open or closed); kept plans are read
    // from the table. FR-M-085: a returned invoice's number finds the customer too (the hit carries the marker).
    final invoiceNos = [
      ...replacePlans
          ? [for (final p in payloadPlans) if (p['invoiceNo'] is String) p['invoiceNo'] as String]
          : [for (final p in storedPlans) if (p.invoiceNo != null && !returned.contains(p.erpPlanId)) p.invoiceNo!],
      ...returnedPlans != null
          ? [for (final p in returnedPlans) if (p['invoiceNo'] is String) p['invoiceNo'] as String]
          : [for (final p in storedReturned) ?p.invoiceNo],
    ];
    // 1.65.0 (FR-CUS-025, FR-M-101): the secondary address and its open request. One saved on this phone stays
    // until the server has answered its mutation; an older server omits the keys and what we had stays.
    final addressWaiting = existing == null
        ? false
        : (await (db.select(db.outbox)
                  ..where((t) => t.entity.equals('customer_secondary_address') & t.state.equals('pending') & t.payloadJson.like('%"customerId":"$id"%')))
                .get())
            .isNotEmpty;
    final secondaryJson = mergeAddressJson(
        server: d['secondaryAddress'], serverHasKey: d.containsKey('secondaryAddress'), stored: existing?.secondaryAddressJson, localWaiting: addressWaiting, isPending: false);
    final secondaryPendingJson = mergeAddressJson(
        server: d['secondaryAddressPending'],
        serverHasKey: d.containsKey('secondaryAddressPending'),
        stored: existing?.secondaryAddressPendingJson,
        localWaiting: addressWaiting,
        isPending: true);
    final search = customerSearchText(
      nameBn: name.bn,
      nameEn: name.en,
      code: d['code'] as String?,
      phones: phones,
      address: [d['address'] as String?, SecondaryAddress.decode(secondaryJson)?.text].whereType<String>().join(' '),
      invoiceNos: invoiceNos,
    );
    final serverPending = (d['pendingFieldPoisha'] as num?)?.toInt() ?? 0;
    // FR-M-117 (owner decision 2026-12-12, display only): "pending in ERP" is the server's figure plus this phone's
    // collections for the customer the server cannot know yet (not sent). It used to be the larger of the server's
    // figure and the stored one, so it never went down: posted, refused or deleted money stayed "pending" for ever
    // and the customer stayed under "paid this month" in every later month.
    final unsent = await db.customSelect(
      "SELECT COALESCE(SUM(amount_poisha), 0) AS s FROM collections WHERE customer_id = ? AND sync_state IN ('queued', 'sending') "
      "AND status NOT IN ('voided', 'resolved_voided', 'resolved_refund', 'rejected') AND not_counted_reason IS NULL",
      variables: [Variable.withString(id)],
      readsFrom: {db.collections},
    ).getSingle();
    final cycle = d['promiseCycle'] is Map ? PromiseCycle.fromJson(d['promiseCycle']) : null;

    await db.into(db.customers).insertOnConflictUpdate(
          CustomersCompanion.insert(
            serverId: id,
            erpCustomerId: Value(d['erpCustomerId'] as String?),
            code: (d['code'] as String?) ?? id,
            nameBn: name.bn,
            nameEn: Value(name.en),
            phonesJson: Value(encodePhones(phoneList)),
            address: Value(d['address'] as String?),
            areaId: Value(d['areaId'] as String?),
            areaName: Value(d['areaName'] as String?),
            lat: Value((loc['lat'] as num?)?.toDouble()),
            lng: Value((loc['lng'] as num?)?.toDouble()),
            locationStatus: Value((loc['status'] as String?) ?? (loc['lat'] == null ? 'missing' : 'ok')),
            totalOutstandingPoisha: Value((d['totalOutstandingPoisha'] as num?)?.toInt() ?? 0),
            installmentPoisha: Value((d['installmentPoisha'] as num?)?.toInt()),
            overduePoisha: Value((d['overduePoisha'] as num?)?.toInt() ?? 0),
            nextDueDate: Value(d['nextDueDate'] as String?),
            daysOverdue: Value((d['daysOverdue'] as num?)?.toInt() ?? 0),
            dueToday: Value(badges.contains('due_today')),
            overdue: Value(badges.contains('overdue')),
            badSuggested: Value(badges.contains('bad_suggested') || d['badSuggestion'] != null),
            badReasonJson: Value(d['badSuggestion'] == null ? null : jsonEncode(d['badSuggestion'])),
            tagState: Value((tag['state'] as String?) ?? 'none'),
            tagSeverity: Value(tag['severity'] as String?),
            tagReason: Value(tag['reason'] == null ? null : jsonEncode({'reason': tag['reason'], 'setBy': tag['setBy'], 'setAt': tag['setAt']})),
            // FR-M-081: the reason code gives the bad tag its colour. A payload that leaves it out for a tag that
            // is still set keeps the code we have.
            tagReasonCode: Value(tag['reasonCode'] is String
                ? tag['reasonCode'] as String
                : (tag['state'] == 'tagged' && existing?.tagState == 'tagged' ? existing?.tagReasonCode : null)),
            lastVisitAt: Value(d['lastVisitAt'] == null ? existing?.lastVisitAt : DateTime.parse(d['lastVisitAt'] as String).toUtc()),
            openPromiseId: Value(promise?['id'] as String?),
            openPromiseDate: Value(promise?['promisedDate'] as String?),
            openPromisePoisha: Value((promise?['promisedAmountPoisha'] as num?)?.toInt()),
            pendingFieldPoisha: Value(serverPending + unsent.read<int>('s')),
            assigneeId: Value(assignee?['id'] as String?),
            assigneeName: Value(assignee?['name'] as String?),
            branchId: Value((branch['id'] ?? d['branchId']) as String?),
            branchCode: Value(branch['code'] as String?),
            branchNameBn: Value(branchName?.bn),
            branchNameEn: Value(branchName?.en),
            erpFetchedAt: Value(d['erpFetchedAt'] == null ? null : DateTime.parse(d['erpFetchedAt'] as String).toUtc()),
            guarantorJson: Value(d['guarantor'] == null ? null : jsonEncode(d['guarantor'])),
            detailedAddress: Value(d['detailedAddress'] as String?),
            directions: Value(d['directions'] as String?),
            erpRiskJson: Value(d['erpRisk'] == null ? null : jsonEncode(d['erpRisk'])),
            searchText: Value(search),
            version: Value((d['version'] as num?)?.toInt() ?? 0),
            // 1.44.0 (FR-M-068): who did this month's work. An older server sends none: keep what we had.
            activityJson: Value(encodeActivity(d) ?? existing?.activityJson),
            // 1.53.0 (FR-M-085): the server's count of returned invoices and whether every invoice was returned.
            // Older servers omit them: 0 / false.
            returnedInvoiceCount: Value((d['returnedInvoiceCount'] as num?)?.toInt() ?? returnedPlans?.length ?? 0),
            onlyReturned: Value((d['onlyReturned'] as bool?) ?? false),
            // 1.54.0 (FR-PRM-007, FR-M-086): the promise cycle as sent. Older servers omit it: state none (contract).
            promiseCycleJson: Value(cycle?.encode()),
            promiseState: Value((cycle ?? PromiseCycle.none).state.name),
            secondaryAddressJson: Value(secondaryJson),
            secondaryAddressPendingJson: Value(secondaryPendingJson),
          ),
        );
    // FR-M-104: the phone notes when a customer becomes mine, for Home's "new assignments" line.
    await noteAssignment(db, customerId: id, existing: existing, after: assignee?['id'] as String?);

    // FR-CUS-023: only ERP-derived rows go (plans, schedule lines). Collections, outbox and media that name a
    // returned plan stay (CLAUDE.md §2.3); the server answers them with PLAN_CLOSED, shown in Problems.
    if (returned.isNotEmpty) {
      final elsewhere = await (db.select(db.plans)..where((t) => t.erpPlanId.isIn(returned) & t.customerId.equals(id).not())).get();
      await (db.delete(db.scheduleLines)..where((t) => t.erpPlanId.isIn(returned))).go();
      await (db.delete(db.plans)..where((t) => t.erpPlanId.isIn(returned))).go();
      // A returned plan held under another customer here: that customer's search text drops its number too.
      await db.reindexCustomerSearch(only: {for (final p in elsewhere) p.customerId});
    }
    final plans = payloadPlans;
    if (replacePlans) {
      final planIds = {...plans.map((p) => p['erpPlanId'] as String), ...storedPlans.map((p) => p.erpPlanId)};
      await (db.delete(db.scheduleLines)..where((t) => t.erpPlanId.isIn(planIds))).go();
      await (db.delete(db.plans)..where((t) => t.customerId.equals(id))).go();
      for (final p in plans) {
        final pid = p['erpPlanId'] as String;
        await db.into(db.plans).insertOnConflictUpdate(PlansCompanion.insert(
              erpPlanId: pid,
              customerId: id,
              product: (p['product'] as String?) ?? '',
              startDate: (p['startDate'] as String?) ?? '',
              finalDueDate: (p['finalDueDate'] as String?) ?? '',
              installmentCount: (p['installmentCount'] as num?)?.toInt() ?? 0,
              totalPayablePoisha: (p['totalPayablePoisha'] as num?)?.toInt() ?? 0,
              downPaymentPoisha: Value((p['downPaymentPoisha'] as num?)?.toInt() ?? 0),
              paidPoisha: (p['paidPoisha'] as num?)?.toInt() ?? 0,
              outstandingPoisha: (p['outstandingPoisha'] as num?)?.toInt() ?? 0,
              status: (p['status'] as String?) ?? 'active',
              badSuggested: Value((p['badSuggested'] as bool?) ?? false),
              kind: Value(planKindOf(p)),
              invoiceNo: Value(p['invoiceNo'] as String?),
              saleDate: Value(p['saleDate'] as String?),
              frequency: Value(p['frequency'] as String?),
              customDays: Value((p['customDays'] as num?)?.toInt()),
              itemsJson: Value(p['items'] == null ? null : jsonEncode(p['items'])),
              guarantorJson: Value(p['guarantor'] == null ? null : jsonEncode(p['guarantor'])),
              writtenOffPoisha: Value((p['writtenOffPoisha'] as num?)?.toInt() ?? 0),
            ));
        for (final s in ((p['schedule'] as List?) ?? const []).cast<Json>()) {
          await db.into(db.scheduleLines).insertOnConflictUpdate(ScheduleLinesCompanion.insert(
                erpPlanId: pid,
                seq: (s['seq'] as num).toInt(),
                dueDate: s['dueDate'] as String,
                amountPoisha: (s['amountPoisha'] as num).toInt(),
                paidPoisha: (s['paidPoisha'] as num?)?.toInt() ?? 0,
                status: (s['status'] as String?) ?? 'upcoming',
                estimated: Value((s['estimated'] as bool?) ?? false),
                lateFeePoisha: Value((s['lateFeePoisha'] as num?)?.toInt() ?? 0),
                rolled: Value((s['rolled'] as bool?) ?? false),
                paidOn: Value(s['paidOn'] as String?),
                daysLate: Value((s['daysLate'] as num?)?.toInt() ?? 0),
                missed: Value((s['missed'] as bool?) ?? false),
                paymentsJson: Value(s['payments'] is List
                    ? jsonEncode([
                        for (final x in (s['payments'] as List).cast<Json>())
                          {'id': x['erpPaymentId'], 'date': x['date'], 'amountPoisha': x['amountPoisha'], 'receiptNo': x['receiptNo']},
                      ])
                    : null),
              ));
        }
      }
    }
    // 1.53.0 (FR-M-085): the returned invoices, replaced as a whole, after the counted plans. Shown with their
    // payments on the customer page only; nothing that counts reads this table.
    if (returnedPlans != null) {
      await (db.delete(db.returnedPlans)..where((t) => t.customerId.equals(id))).go();
      for (final p in returnedPlans) {
        await db.into(db.returnedPlans).insertOnConflictUpdate(ReturnedPlansCompanion.insert(
              erpPlanId: p['erpPlanId'] as String,
              customerId: id,
              product: Value((p['product'] as String?) ?? ''),
              kind: Value(planKindOf(p)),
              invoiceNo: Value(p['invoiceNo'] as String?),
              saleDate: Value(p['saleDate'] as String?),
              totalPayablePoisha: Value((p['totalPayablePoisha'] as num?)?.toInt() ?? 0),
              paidPoisha: Value((p['paidPoisha'] as num?)?.toInt() ?? 0),
              outstandingPoisha: Value((p['outstandingPoisha'] as num?)?.toInt() ?? 0),
              status: Value((p['status'] as String?) ?? 'closed'),
              itemsJson: Value(p['items'] == null ? null : jsonEncode(p['items'])),
              paymentsJson: Value(jsonEncode([
                for (final x in ((p['payments'] as List?) ?? const []).whereType<Json>())
                  if (x['date'] is String)
                    {
                      'id': x['erpPaymentId'],
                      'date': x['date'],
                      'amountPoisha': (x['amountPoisha'] as num?)?.toInt() ?? 0,
                      'receiptNo': x['receiptNo'],
                      'method': x['method'],
                      'methodLabel': x['methodLabel'],
                      'reversed': x['reversed'] == true,
                    },
              ])),
            ));
      }
    }
    final payments = (d['payments'] as List?)?.cast<Json>();
    if (payments != null) {
      await (db.delete(db.erpPayments)..where((t) => t.customerId.equals(id))).go();
      for (final p in payments.take(20)) {
        await db.into(db.erpPayments).insertOnConflictUpdate(ErpPaymentsCompanion.insert(
              erpPaymentId: p['erpPaymentId'] as String,
              customerId: id,
              planId: Value((p['erpPlanId'] ?? p['planId']) as String?),
              date: p['date'] as String,
              amountPoisha: (p['amountPoisha'] as num).toInt(),
              method: (p['method'] as String?) ?? 'cash',
              source: (p['source'] as String?) ?? 'office',
              receiptNo: Value(p['receiptNo'] as String?),
              reversed: Value((p['reversed'] as bool?) ?? false),
              methodLabel: Value(p['methodLabel'] as String?),
              collectorName: Value(p['collectorName'] as String?),
              referrerName: Value(p['referrerName'] as String?),
              returned: Value(p['returned'] == true),
              advance: Value((p['advance'] as bool?) ?? false),
              discountPoisha: Value((p['discountPoisha'] as num?)?.toInt() ?? 0),
            ));
      }
    }
    final reg = _registry();
    for (final n in ((d['recentNotes'] as List?) ?? const []).cast<Json>()) {
      await reg.pullFor('note')?.upsert(db, (n['id'] ?? n['clientId']) as String, n);
    }
    if (promise != null) await reg.pullFor('promise')?.upsert(db, promise['id'] as String, promise);
  }

  /// Tombstone: customer left this user's scope (handover, reassignment).
  /// Removed only after this device's pending mutations for it are synced
  /// (04-architecture §6); otherwise kept and retried on the next pull.
  @override
  Future<void> delete(AppDatabase db, String id, {String? reason}) => removeIfNothingUnsent(db, id);

  /// FR-M-128: a customer a full resync did not send has left my scope (privacy: not kept on the phone).
  @override
  Future<Set<String>> storedServerIds(AppDatabase db) async => {for (final c in await db.select(db.customers).get()) c.serverId};

  /// Removes the customer and its invoices and payments, unless this phone still has unsent work naming it.
  static Future<void> removeIfNothingUnsent(AppDatabase db, String id) async {
    final pending = await (db.select(db.outbox)..where((t) => t.state.isNotIn(const ['done', 'discarded']) & t.payloadJson.like('%"customerId":"$id"%'))).get();
    if (pending.isNotEmpty) {
      await (db.update(db.customers)..where((t) => t.serverId.equals(id))).write(const CustomersCompanion(assigneeId: Value('__leaving__')));
      return;
    }
    final planIds = (await (db.select(db.plans)..where((t) => t.customerId.equals(id))).get()).map((p) => p.erpPlanId).toList();
    await (db.delete(db.scheduleLines)..where((t) => t.erpPlanId.isIn(planIds))).go();
    await (db.delete(db.plans)..where((t) => t.customerId.equals(id))).go();
    await (db.delete(db.returnedPlans)..where((t) => t.customerId.equals(id))).go();
    await (db.delete(db.erpPayments)..where((t) => t.customerId.equals(id))).go();
    await (db.delete(db.customers)..where((t) => t.serverId.equals(id))).go();
  }
}

/// FR-M-124: customers whose removal waited for this phone's unsent work about them ([CustomerPullHandler.delete]
/// marks them `__leaving__`) are removed once nothing unsent names them. The tombstone does not come again (the
/// cursor moved on), so they used to stay for ever: hidden from the list, but in totals, search and direct links.
/// Called after each good sync. Returns how many were removed.
Future<int> finishLeavingCustomers(AppDatabase db) async {
  final leaving = await (db.select(db.customers)..where((t) => t.assigneeId.equals('__leaving__'))).get();
  var n = 0;
  for (final c in leaving) {
    await db.transaction(() => CustomerPullHandler.removeIfNothingUnsent(db, c.serverId));
    if (await (db.select(db.customers)..where((t) => t.serverId.equals(c.serverId))).getSingleOrNull() == null) n++;
  }
  return n;
}

class PlanWithSchedule {
  const PlanWithSchedule(this.plan, this.schedule);
  final PlanRow plan;
  final List<ScheduleLineRow> schedule;

  /// Lines the ERP rolled forward (amount 0) are hidden so the schedule matches the office's.
  List<ScheduleLineRow> get visibleSchedule => schedule.where((s) => !s.rolled).toList();
  int get rolledCount => schedule.where((s) => s.rolled).length;

  /// Lines with nothing left on them (a partly paid line is not counted as paid).
  int get paidCount => visibleSchedule.where((s) => lineMoney(amountPoisha: s.amountPoisha, paidPoisha: s.paidPoisha).settled).length;

  /// Open installments and the overdue money of this invoice (unpaid part only).
  PlanDues get dues => planDues(visibleSchedule.map((s) => (status: s.status, amountPoisha: s.amountPoisha, paidPoisha: s.paidPoisha)));

  /// Next installment and missed lines as of [today] (Dhaka business date).
  PlanGlance glance(String today) => planGlance(visibleSchedule.map((s) => (dueDate: s.dueDate, status: s.status, amountPoisha: s.amountPoisha, paidPoisha: s.paidPoisha)), today);

  /// The invoice date: the sale date, else the first installment date.
  String? get invoiceDate => (plan.saleDate != null && plan.saleDate!.isNotEmpty) ? plan.saleDate : (plan.startDate.isNotEmpty ? plan.startDate : null);

  /// Installments to show: the visible lines when the ERP sent a schedule, else the plan's count.
  int get shownCount => schedule.isEmpty ? plan.installmentCount : visibleSchedule.length;

  bool get credit => plan.kind == 'credit';

  /// A cash sale (contract 1.44.0; unknown kinds too): no schedule, never due or collectable.
  bool get cash => isCashKind(plan.kind);

  /// Returned (closed) or cancelled in the ERP: shown muted, never offered for collection.
  /// A cash sale's `closed` means money is still owed (contract 1.44.0), not returned.
  bool get closedInErp => plan.status == 'cancelled' || (plan.status == 'closed' && !cash);

  /// Money can be taken against it: not returned/cancelled/settled and something is still owed.
  bool get collectable => isCollectablePlan(status: plan.status, outstandingPoisha: plan.outstandingPoisha, kind: plan.kind);

  List<PlanItem> get items => decodePlanItems(plan.itemsJson);
  Guarantor? get guarantor => Guarantor.parse(plan.guarantorJson);
}

/// Local reads for the customers feature (all from SQLite, offline).
class CustomerRepository {
  CustomerRepository(this._db);
  final AppDatabase _db;

  /// Every customer with its open invoices counted by kind and their numbers (FR-M-066, FR-M-067), in one
  /// SQL read: the invoice-type chips, the row label and the Home row read these, never the widgets.
  Stream<List<Customer>> watchAll() => _withInvoices(
        "WHERE c.assignee_id IS NULL OR c.assignee_id != '__leaving__' ORDER BY c.name_bn",
        const [],
      ).watch().map((rows) => rows.map(_customerOf).toList());

  Stream<Customer?> watchOne(String id) =>
      _withInvoices('WHERE c.server_id = ?', [Variable.withString(id)]).watch().map((rows) => rows.isEmpty ? null : _customerOf(rows.first));

  /// An installment or credit invoice is open when [isCollectablePlan] says so: something still owed, not
  /// returned, cancelled or settled. Cash sales (and unknown kinds, [isCashKind]) are never open.
  static const _open =
      "p.customer_id = c.server_id AND p.kind IN ('installment', 'credit') AND p.outstanding_poisha > 0 AND p.status NOT IN ('closed', 'cancelled', 'completed')";

  /// A cash sale counts while it stands: anything but cancelled (its `closed` means still owed).
  static const _cash = "p.customer_id = c.server_id AND p.kind NOT IN ('installment', 'credit') AND p.status != 'cancelled'";

  Selectable<QueryRow> _withInvoices(String tail, List<Variable<Object>> vars) => _db.customSelect(
        'SELECT c.*, '
        "(SELECT COUNT(*) FROM plans p WHERE $_open AND p.kind = 'installment') AS open_installment, "
        "(SELECT COUNT(*) FROM plans p WHERE $_open AND p.kind = 'credit') AS open_credit, "
        '(SELECT COUNT(*) FROM plans p WHERE $_cash) AS open_cash, '
        "(SELECT GROUP_CONCAT(invoice_no, char(31)) FROM (SELECT p.invoice_no FROM plans p WHERE $_open AND p.invoice_no IS NOT NULL AND p.invoice_no != '' "
        'ORDER BY p.sale_date DESC, p.invoice_no DESC)) AS open_invoice_nos, '
        // FR-M-081: the newest visit the phone holds, mine (visits) and a colleague's (colleague_activities),
        // each through its (customer, time DESC) index. Read only; those tables belong to the visits feature.
        '(SELECT v.outcome FROM visits v WHERE v.customer_id = c.server_id ORDER BY v.check_in_at DESC LIMIT 1) AS own_visit_outcome, '
        '(SELECT v.check_in_at FROM visits v WHERE v.customer_id = c.server_id ORDER BY v.check_in_at DESC LIMIT 1) AS own_visit_at, '
        "(SELECT a.outcome FROM colleague_activities a WHERE a.customer_id = c.server_id AND a.kind = 'visit' ORDER BY a.at DESC LIMIT 1) AS colleague_visit_outcome, "
        "(SELECT a.at FROM colleague_activities a WHERE a.customer_id = c.server_id AND a.kind = 'visit' ORDER BY a.at DESC LIMIT 1) AS colleague_visit_at "
        'FROM customers c $tail',
        variables: vars,
        readsFrom: {_db.customers, _db.plans, _db.visits, _db.colleagueActivities},
      );

  Customer _customerOf(QueryRow r) {
    final nos = r.readNullable<String>('open_invoice_nos');
    return Customer(
      _db.customers.map(r.data),
      kinds: InvoiceKinds(
        installment: r.read<int>('open_installment'),
        credit: r.read<int>('open_credit'),
        cash: r.read<int>('open_cash'),
      ),
      invoiceNos: nos == null || nos.isEmpty ? const [] : nos.split(String.fromCharCode(31)),
      lastVisit: latestVisit(
        own: _visit(r.readNullable<String>('own_visit_outcome'), r.readNullable<DateTime>('own_visit_at')),
        colleague: _visit(r.readNullable<String>('colleague_visit_outcome'), r.readNullable<DateTime>('colleague_visit_at')),
      ),
    );
  }

  static LastVisit? _visit(String? outcome, DateTime? at) => at == null ? null : (outcome: outcome ?? 'other', at: at);

  /// Who made the open promise of each customer that has one (Home row "promised by", FR-M-067): the
  /// promise's `createdByName` (contract 1.31.0; null on the phone means the user made it, shown as [myName]),
  /// else a colleague's promise from `colleague_activities`. Read only; the promises feature owns its table.
  Stream<Map<String, String>> watchPromiseMakers({required String? myName}) =>
      _promiseMakersQuery().watch().map((rows) => _promiseMakersOf(rows, myName));

  Selectable<QueryRow> _promiseMakersQuery({String? customerId}) => _db.customSelect(
        'SELECT c.server_id AS cid, p.client_id AS pid, p.created_by_name AS pname, ca.staff_name AS cname '
        'FROM customers c '
        'LEFT JOIN promises p ON p.client_id = c.open_promise_id OR p.server_id = c.open_promise_id '
        "LEFT JOIN colleague_activities ca ON ca.id = 'promise:' || c.open_promise_id "
        'WHERE c.open_promise_id IS NOT NULL${customerId == null ? '' : ' AND c.server_id = ?'}',
        variables: [if (customerId != null) Variable.withString(customerId)],
        readsFrom: {_db.customers, _db.promises, _db.colleagueActivities},
      );

  static Map<String, String> _promiseMakersOf(List<QueryRow> rows, String? myName) {
    final out = <String, String>{};
    for (final r in rows) {
      final name = promiseMakerName(
        ownRow: r.readNullable<String>('pid') != null,
        createdByName: r.readNullable<String>('pname'),
        colleagueName: r.readNullable<String>('cname'),
        myName: myName,
      );
      if (name != null) out[r.read<String>('cid')] = name;
    }
    return out;
  }

  /// Who did this month's work on one customer (FR-M-068): the latest visit of the month, the ERP payments'
  /// collectors and the open promise's maker. Names already on the phone only; each is null when unknown.
  Stream<MonthPeople> watchMonthPeople(String customerId, {required String today, required String? myName, required String? myUserId}) {
    final month = today.substring(0, 7);
    // One drift stream that fires on any change to the tables read below, then reads them once. Several
    // combined streams would cancel one after another and leave drift's close timers behind the screen.
    final trigger = _db.customSelect('SELECT 1', readsFrom: {_db.visits, _db.colleagueActivities, _db.erpPayments, _db.promises, _db.customers}).watch();
    return trigger.asyncMap((_) async {
      final mine = await (_db.select(_db.visits)
            ..where((t) => t.customerId.equals(customerId))
            ..orderBy([(t) => OrderingTerm.desc(t.checkInAt)])
            ..limit(5))
          .get();
      final colleagues = await (_db.select(_db.colleagueActivities)
            ..where((t) => t.customerId.equals(customerId) & t.kind.equals('visit'))
            ..orderBy([(t) => OrderingTerm.desc(t.at)])
            ..limit(5))
          .get();
      final payments = await (_db.select(_db.erpPayments)
            ..where((t) => t.customerId.equals(customerId) & t.date.like('$month%') & t.reversed.equals(false) & t.returned.equals(false))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .get();
      final makers = _promiseMakersOf(await _promiseMakersQuery(customerId: customerId).get(), myName);
      final row = await (_db.select(_db.customers)..where((t) => t.serverId.equals(customerId))).getSingleOrNull();
      return monthPeopleOf(
        server: ServerActivity.parse(row?.activityJson),
        today: today,
        myName: myName,
        myVisits: [for (final v in mine) (at: v.checkInAt, userName: v.userName, byMe: v.userId == null || v.userId == myUserId)],
        colleagueVisits: [for (final a in colleagues) (at: a.at, name: a.staffName)],
        paymentPeople: [for (final p in payments) paymentPersonName(source: p.source, referrerName: p.referrerName, collectorName: p.collectorName)],
        promiseBy: makers[customerId],
      );
    });
  }

  Future<Customer?> getOne(String id) async {
    final r = await (_db.select(_db.customers)..where((t) => t.serverId.equals(id))).getSingleOrNull();
    return r == null ? null : Customer(r);
  }

  Stream<List<PlanWithSchedule>> watchPlans(String customerId) {
    final plans = (_db.select(_db.plans)..where((t) => t.customerId.equals(customerId))).watch();
    return plans.asyncMap((ps) async {
      final out = <PlanWithSchedule>[];
      for (final p in ps) {
        final lines = await (_db.select(_db.scheduleLines)
              ..where((t) => t.erpPlanId.equals(p.erpPlanId))
              ..orderBy([(t) => OrderingTerm.asc(t.seq)]))
            .get();
        out.add(PlanWithSchedule(p, lines));
      }
      return out;
    });
  }

  /// The customer's invoices returned in the ERP (FR-M-085, contract 1.53.0), newest sale first. Shown in their
  /// own section of the customer page with their payments; never counted and never collectable.
  Stream<List<ReturnedPlan>> watchReturnedPlans(String customerId) => (_db.select(_db.returnedPlans)
        ..where((t) => t.customerId.equals(customerId))
        ..orderBy([(t) => OrderingTerm.desc(t.saleDate), (t) => OrderingTerm.desc(t.invoiceNo)]))
      .watch()
      .map((rows) => [for (final r in rows) ReturnedPlan(r)]);

  /// Plans (invoices) that already have an ERP payment on [day] (not removed, not an
  /// advance). The ERP takes one payment per installment invoice per day (OD-27).
  Stream<Set<String>> watchPlansPaidOn(String customerId, String day) => (_db.select(_db.erpPayments)
        ..where((t) => t.customerId.equals(customerId) & t.date.equals(day) & t.reversed.equals(false) & t.returned.equals(false) & t.advance.equals(false) & t.planId.isNotNull()))
      .watch()
      .map((rows) => {for (final r in rows) r.planId!});

  /// Every invoice on the phone, in the shape the invoice totals need (FR-M-052): who it belongs to,
  /// its status and what it still owes.
  Stream<List<({String customerId, String status, int outstandingPoisha, String kind})>> watchPlanSummaries() => (_db.selectOnly(_db.plans)
        ..addColumns([_db.plans.customerId, _db.plans.status, _db.plans.outstandingPoisha, _db.plans.kind]))
      .watch()
      .map((rows) => [
            for (final r in rows)
              (
                customerId: r.read(_db.plans.customerId)!,
                status: r.read(_db.plans.status)!,
                outstandingPoisha: r.read(_db.plans.outstandingPoisha)!,
                kind: r.read(_db.plans.kind)!,
              ),
          ]);

  /// ERP money per customer in the month of [today] (FR-M-038): only this month's rows are read.
  Stream<Map<String, int>> watchPaidThisMonth(String today) => (_db.select(_db.erpPayments)
        // FR-M-085: a payment to a returned invoice is shown, never counted (no "paid this month" mark or filter).
        ..where((t) => t.date.like('${today.substring(0, 7)}%') & t.reversed.equals(false) & t.returned.equals(false)))
      .watch()
      .map((rows) => paidThisMonth(rows.map((r) => (customerId: r.customerId, date: r.date, amountPoisha: r.amountPoisha, reversed: r.reversed)), today));

  Stream<List<ErpPaymentRow>> watchPayments(String customerId) => (_db.select(_db.erpPayments)
        ..where((t) => t.customerId.equals(customerId))
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();

  /// Called by other features through the barrel (never by touching the
  /// table directly): a field collection was recorded locally.
  ///
  /// FR-M-086 (1.54.0): the money also moves the promise cycle at once, offline: a broken promise is resolved by a
  /// payment, a partial one when the promised amount is reached ([PromiseCycle.withLocalPayment]). The server's
  /// cycle replaces it on the next pull.
  Future<void> applyLocalCollection(String customerId, int amountPoisha, DateTime at) async {
    final c = await getOne(customerId);
    if (c == null) return;
    final before = c.promiseCycle;
    final after = before.withLocalPayment(amountPoisha);
    await (_db.update(_db.customers)..where((t) => t.serverId.equals(customerId))).write(
      CustomersCompanion(
        pendingFieldPoisha: Value(c.row.pendingFieldPoisha + amountPoisha),
        lastVisitAt: Value(at),
        promiseCycleJson: identical(before, after) ? const Value.absent() : Value(after.encode()),
        promiseState: identical(before, after) ? const Value.absent() : Value(after.state.name),
      ),
    );
  }

  Future<void> applyLocalVisit(String customerId, DateTime at) =>
      (_db.update(_db.customers)..where((t) => t.serverId.equals(customerId))).write(CustomersCompanion(lastVisitAt: Value(at)));

  /// A promise saved ([id] set) or cancelled ([id] null) on this phone. FR-M-086 (1.54.0): a saved promise makes the
  /// customer's cycle `open` at once, offline, so they leave the broken list ([PromiseCycle.withLocalPromise]);
  /// [createdDate] is today in Dhaka. A cancel leaves the cycle as it is: the state then comes from an earlier
  /// promise, which only the server knows; its next answer sets it.
  Future<void> applyLocalPromise(String customerId, {required String? id, required String? date, required int? amountPoisha, String? createdDate, String? createdByName}) async {
    PromiseCycle? cycle;
    if (id != null && date != null && createdDate != null) {
      final c = await getOne(customerId);
      cycle = (c?.promiseCycle ?? PromiseCycle.none).withLocalPromise(
        id: id,
        createdDate: createdDate,
        promisedDate: date,
        amountPoisha: amountPoisha ?? 0,
        createdByName: createdByName,
      );
    }
    await (_db.update(_db.customers)..where((t) => t.serverId.equals(customerId))).write(
      CustomersCompanion(
        openPromiseId: Value(id),
        openPromiseDate: Value(date),
        openPromisePoisha: Value(amountPoisha),
        promiseCycleJson: cycle == null ? const Value.absent() : Value(cycle.encode()),
        promiseState: cycle == null ? const Value.absent() : Value(cycle.state.name),
      ),
    );
  }

  Future<void> applyLocalTag(String customerId, {required String state, String? severity, String? reasonCode, String? reasonJson}) =>
      (_db.update(_db.customers)..where((t) => t.serverId.equals(customerId))).write(
        CustomersCompanion(tagState: Value(state), tagSeverity: Value(severity), tagReasonCode: Value(reasonCode), tagReason: Value(reasonJson)),
      );
}

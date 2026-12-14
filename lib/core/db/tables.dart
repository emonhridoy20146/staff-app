import 'package:drift/drift.dart';

// Local tables — docs/06-data-model.md. Money = INTEGER poisha. Instants =
// INTEGER epoch ms UTC (drift DateTime stored as unix ms, see
// AppDatabase options). Business dates = TEXT YYYY-MM-DD (Dhaka).
//
// Owner feature is noted on every table. Features never query another
// feature's tables directly; they go through that feature's public barrel.

// ── customers (feature: customers) ───────────────────────────────────────────
@DataClassName('CustomerRow')
class Customers extends Table {
  TextColumn get serverId => text()();
  TextColumn get erpCustomerId => text().nullable()();
  TextColumn get code => text()();
  TextColumn get nameBn => text()();
  TextColumn get nameEn => text().nullable()();
  TextColumn get phonesJson => text().withDefault(const Constant('[]'))();
  TextColumn get address => text().nullable()();
  TextColumn get areaId => text().nullable()();
  TextColumn get areaName => text().nullable()();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  TextColumn get locationStatus => text().withDefault(const Constant('ok'))();
  IntColumn get totalOutstandingPoisha => integer().withDefault(const Constant(0))();
  IntColumn get installmentPoisha => integer().nullable()();
  IntColumn get overduePoisha => integer().withDefault(const Constant(0))();
  TextColumn get nextDueDate => text().nullable()();
  IntColumn get daysOverdue => integer().withDefault(const Constant(0))();
  BoolColumn get dueToday => boolean().withDefault(const Constant(false))();
  BoolColumn get overdue => boolean().withDefault(const Constant(false))();
  BoolColumn get badSuggested => boolean().withDefault(const Constant(false))();
  TextColumn get badReasonJson => text().nullable()();
  TextColumn get tagState => text().withDefault(const Constant('none'))();
  TextColumn get tagSeverity => text().nullable()();
  TextColumn get tagReason => text().nullable()();
  DateTimeColumn get lastVisitAt => dateTime().nullable()();
  TextColumn get openPromiseId => text().nullable()();
  TextColumn get openPromiseDate => text().nullable()();
  IntColumn get openPromisePoisha => integer().nullable()();
  IntColumn get pendingFieldPoisha => integer().withDefault(const Constant(0))();
  TextColumn get assigneeId => text().nullable()();
  DateTimeColumn get erpFetchedAt => dateTime().nullable()();
  TextColumn get guarantorJson => text().nullable()();
  // v7 (0.10.0, contract 1.13.0): from the real ERP.
  TextColumn get detailedAddress => text().nullable()();
  TextColumn get directions => text().nullable()();
  TextColumn get erpRiskJson => text().nullable()();
  // v8 (0.11.0, contract 1.19.0): staff see the whole branch and may work in several branches.
  TextColumn get branchId => text().nullable()();
  TextColumn get branchCode => text().nullable()();
  TextColumn get branchNameBn => text().nullable()();
  TextColumn get branchNameEn => text().nullable()();
  TextColumn get assigneeName => text().nullable()();
  TextColumn get searchText => text().withDefault(const Constant(''))();
  IntColumn get version => integer().withDefault(const Constant(0))();
  // v16 (contract 1.44.0, FR-M-068): the server's `CustomerActivity` as sent (who visited, paid and
  // promised this month), plus `lastVisitByName` of the list row. Null until a 1.44.0 server sends it.
  TextColumn get activityJson => text().nullable()();
  // v20 (FR-M-081): the reason code of the tag as the contract sends it (`Tag.reasonCode`: absconded,
  // refused_to_pay, fraud_suspected, repeated_broken_promise, plan_ended_unpaid, other; unknown kept as sent),
  // so each bad-tag reason has its own colour. Null = not known yet (shown in the generic bad colour).
  TextColumn get tagReasonCode => text().nullable()();
  // v21 (contract 1.53.0, FR-CUS-024, FR-M-085): invoices of the customer returned in the ERP, as the server counts
  // them (never in any total), and whether every invoice was returned (the row shows the marker and does not open).
  IntColumn get returnedInvoiceCount => integer().withDefault(const Constant(0))();
  BoolColumn get onlyReturned => boolean().withDefault(const Constant(false))();
  // v22 (contract 1.54.0, FR-PRM-007, FR-M-086): where the customer stands with promises. `promiseCycleJson` is the
  // server's `CustomerPromiseCycle` as sent (null = an older server sent none: state none); `promiseState` is its
  // `state` (none | open | broken | partial | resolved), a column of its own so the broken list and its counts read
  // one indexed value. A promise or collection saved on this phone moves both until the server answers.
  TextColumn get promiseCycleJson => text().nullable()();
  TextColumn get promiseState => text().withDefault(const Constant('none'))();
  // v26 (contract 1.65.0, FR-CUS-025, FR-M-101): the secondary address kept in FOS next to the ERP `address`, and the
  // open request to change or remove it, as the server sent them (`CustomerSecondaryAddress`,
  // `CustomerSecondaryAddressPending`); null = none. One saved on this phone and not yet answered carries `local`.
  TextColumn get secondaryAddressJson => text().nullable()();
  TextColumn get secondaryAddressPendingJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {serverId};
}

@DataClassName('PlanRow')
class Plans extends Table {
  TextColumn get erpPlanId => text()();
  TextColumn get customerId => text()();
  TextColumn get product => text()();
  TextColumn get startDate => text()();
  TextColumn get finalDueDate => text()();
  IntColumn get installmentCount => integer()();
  IntColumn get totalPayablePoisha => integer()();
  IntColumn get downPaymentPoisha => integer().withDefault(const Constant(0))();
  IntColumn get paidPoisha => integer()();
  IntColumn get outstandingPoisha => integer()();
  TextColumn get status => text()();
  BoolColumn get badSuggested => boolean().withDefault(const Constant(false))();
  // v7 (0.10.0, contract 1.13.0): one plan = one ERP invoice.
  /// installment | credit | cash (contract 1.44.0); any other value is kept as sent and treated as cash
  TextColumn get kind => text().withDefault(const Constant('installment'))();
  TextColumn get invoiceNo => text().nullable()();
  TextColumn get saleDate => text().nullable()();
  /// monthly | weekly | daily | custom (installment plans only)
  TextColumn get frequency => text().nullable()();
  IntColumn get customDays => integer().nullable()();
  TextColumn get itemsJson => text().nullable()();
  TextColumn get guarantorJson => text().nullable()();
  IntColumn get writtenOffPoisha => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {erpPlanId};
}

@DataClassName('ScheduleLineRow')
class ScheduleLines extends Table {
  TextColumn get erpPlanId => text()();
  IntColumn get seq => integer()();
  TextColumn get dueDate => text()();
  IntColumn get amountPoisha => integer()();
  IntColumn get paidPoisha => integer()();
  TextColumn get status => text()();
  BoolColumn get estimated => boolean().withDefault(const Constant(false))();
  // v7 (0.10.0): late fee inside amountPoisha; a line the ERP rolled forward (amount 0, hidden).
  IntColumn get lateFeePoisha => integer().withDefault(const Constant(0))();
  BoolColumn get rolled => boolean().withDefault(const Constant(false))();
  // v11 (contract 1.14.0, FR-M-054): the ERP's own record of how the line was paid.
  TextColumn get paidOn => text().nullable()();
  IntColumn get daysLate => integer().withDefault(const Constant(0))();
  BoolColumn get missed => boolean().withDefault(const Constant(false))();
  /// [{"id","date","amountPoisha","receiptNo"}] — ERP payments that went to this line, oldest first.
  TextColumn get paymentsJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {erpPlanId, seq};
}

@DataClassName('ErpPaymentRow')
class ErpPayments extends Table {
  TextColumn get erpPaymentId => text()();
  TextColumn get customerId => text()();
  TextColumn get planId => text().nullable()();
  TextColumn get date => text()();
  IntColumn get amountPoisha => integer()();
  TextColumn get method => text()();
  TextColumn get source => text()();
  TextColumn get receiptNo => text().nullable()();
  BoolColumn get reversed => boolean().withDefault(const Constant(false))();
  // v7 (0.10.0, contract 1.13.0)
  TextColumn get methodLabel => text().nullable()();
  TextColumn get collectorName => text().nullable()();
  BoolColumn get advance => boolean().withDefault(const Constant(false))();
  IntColumn get discountPoisha => integer().withDefault(const Constant(0))();
  // v16 (contract 1.44.0): the ERP referrer of an office payment.
  TextColumn get referrerName => text().nullable()();
  // v21 (contract 1.53.0, FR-M-085): the payment went to an invoice returned in the ERP. Shown, never counted.
  BoolColumn get returned => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {erpPaymentId};
}

/// v21 (contract 1.53.0, FR-CUS-024, FR-M-085, ADR-M46): the customer's invoices returned in the ERP
/// (`CustomerDetail.returnedPlans`). A table of their own, apart from `plans`, so no total, count, filter or
/// picker that reads `plans` can ever count one. Shown on the customer page only, with their payments.
@DataClassName('ReturnedPlanRow')
class ReturnedPlans extends Table {
  TextColumn get erpPlanId => text()();
  TextColumn get customerId => text()();
  TextColumn get product => text().withDefault(const Constant(''))();
  TextColumn get kind => text().withDefault(const Constant('installment'))();
  TextColumn get invoiceNo => text().nullable()();
  TextColumn get saleDate => text().nullable()();
  IntColumn get totalPayablePoisha => integer().withDefault(const Constant(0))();
  IntColumn get paidPoisha => integer().withDefault(const Constant(0))();
  IntColumn get outstandingPoisha => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('closed'))();
  TextColumn get itemsJson => text().nullable()();
  /// The ERP payments posted against it (`Plan.payments`, each `returned: true`), as sent.
  TextColumn get paymentsJson => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {erpPlanId};
}

@DataClassName('LocationProposalRow')
class LocationProposals extends Table {
  TextColumn get clientId => text()();
  TextColumn get customerId => text()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  RealColumn get accuracyM => real()();
  TextColumn get photoMediaClientId => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  /// Manager's reason when rejected (v3, contract 1.7.0).
  TextColumn get decisionReason => text().nullable()();

  /// v5 (contract 1.11.0): `gps` (the phone's own fix, before 0.8.0) or
  /// `map` (the point under the pin on the map; [accuracyM] is then 0).
  TextColumn get method => text().withDefault(const Constant('gps'))();

  /// v5: where the phone was when a `map` pin was picked (GeoFix JSON),
  /// sent as `deviceGeo` so the manager sees how far away the staff was.
  TextColumn get deviceGeoJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

// ── collections (feature: collections) ───────────────────────────────────────
@DataClassName('CollectionRow')
class Collections extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  TextColumn get customerId => text()();
  TextColumn get customerName => text()();
  TextColumn get customerCode => text()();
  TextColumn get erpPlanId => text().nullable()();
  IntColumn get amountPoisha => integer()();
  TextColumn get method => text()();
  TextColumn get transactionRef => text().nullable()();
  TextColumn get receiptNo => text().unique()();
  TextColumn get physicalReceiptNo => text().nullable()();
  TextColumn get payerName => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get recordedAt => dateTime()();
  DateTimeColumn get deviceTime => dateTime()();
  TextColumn get businessDate => text()();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  RealColumn get accuracyM => real().nullable()();
  BoolColumn get mock => boolean().withDefault(const Constant(false))();
  TextColumn get visitClientId => text().nullable()();
  TextColumn get photoMediaClientId => text().nullable()();

  /// queued | received | posting | posted | conflict | posting_failed |
  /// resolved_posted | resolved_refund | resolved_voided | voided | rejected
  TextColumn get status => text().withDefault(const Constant('queued'))();
  TextColumn get erpReceiptNo => text().nullable()();

  /// Why this collection no longer counts as money (v29, contract 1.82.0, FR-M-116): `withdrawn`, `voided`,
  /// `refunded` or `reversed_in_erp` (the office removed the payment in the ERP after it was posted; [status]
  /// stays `posted`). Null = it counts, or the server has not said (then [status] decides, as before).
  TextColumn get notCountedReason => text().nullable()();

  /// When the ERP removed the payment (v29); null otherwise.
  DateTimeColumn get erpReversedAt => dateTime().nullable()();

  /// The server's answer to "recorded at the customer's pin?" (v30, contract 1.96.0, FR-M-143): `near`, `far`,
  /// `uncertain`, `no_pin` or `no_location`. Null until the server sends it (not synced yet, an older server).
  TextColumn get pinCheck => text().nullable()();

  /// The amount before the first edit (v12, contract 1.33.0); null = never edited.
  IntColumn get previousAmountPoisha => integer().nullable()();

  /// Who voided it (v12, contract 1.33.0): `withdrawn` (the collector) or `admin` (the office); null = not voided.
  TextColumn get voidedKind => text().nullable()();
  TextColumn get voidedByName => text().nullable()();
  TextColumn get voidedReason => text().nullable()();

  /// The deposit that handed it in (v14, contract 1.35.0, FR-M-059): the local deposit's clientId
  /// from the moment the deposit is saved on this phone (so it locks at once, offline too), then
  /// the server's `depositId` on pull. Null = still in my hand: may be changed or deleted.
  /// Cleared again when the server refuses that deposit (the collection is back in hand).
  TextColumn get depositId => text().nullable()();
  DateTimeColumn get depositedAt => dateTime().nullable()();
  TextColumn get conflictCode => text().nullable()();
  TextColumn get conflictMessage => text().nullable()();

  /// FR-M-148 (contract 1.100.0 `conflict.resolutionHint`): what happens next: manager_review | office_fix |
  /// sent_for_approval; null from an older server (the card says what it said before). Shown, never acted on.
  TextColumn get conflictHint => text().nullable()();

  /// FR-M-148 (contract 1.100.0 `conflict.notifiedAt`): when the office was alerted; null when not known.
  DateTimeColumn get conflictNotifiedAt => dateTime().nullable()();
  TextColumn get resolutionText => text().nullable()();
  TextColumn get flagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  /// The invoice this money was taken for, as the phone saw it at save time (v27, FR-M-104): its number, its
  /// total bill and what was still due on it before this payment (the ERP's outstanding minus this phone's other
  /// collections on it still waiting for the ERP). Field-calculated, shown on the receipt only with the
  /// "final when the ERP updates" label; never an official balance. Null = no invoice chosen, or a collection
  /// from before v27 / pulled from the server (the receipt then has no invoice lines).
  TextColumn get planInvoiceNo => text().nullable()();
  IntColumn get planTotalPoisha => integer().nullable()();
  IntColumn get planDueBeforePoisha => integer().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

@DataClassName('ReceiptBlockRow')
class ReceiptBlocks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get prefix => text()();
  TextColumn get businessDate => text()();
  IntColumn get fromSeq => integer()();
  IntColumn get toSeq => integer()();
  IntColumn get lastUsed => integer()();

  /// true for the device-reserved offline fallback series (`…-OFF{seq}`).
  BoolColumn get offline => boolean().withDefault(const Constant(false))();
}

// ── cash (feature: cash) ─────────────────────────────────────────────────────
@DataClassName('CashPositionRow')
class CashPositions extends Table {
  @override
  String get tableName => 'cash_position';
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get serverOnHandPoisha => integer()();
  IntColumn get limitPoisha => integer()();
  IntColumn get pendingDepositsPoisha => integer().withDefault(const Constant(0))();
  DateTimeColumn get asOf => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DepositRow')
class Deposits extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  IntColumn get amountPoisha => integer()();
  TextColumn get destination => text()();
  TextColumn get reference => text().nullable()();
  TextColumn get slipMediaClientId => text().nullable()();
  DateTimeColumn get depositedAt => dateTime()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get rejectReason => text().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  /// v14 (contract 1.35.0): what the deposit handed in besides [amountPoisha] (cash): the number of
  /// collections, and the mobile banking / bank money and its count. The phone's estimate at save
  /// time, then the server's on pull; null on deposits from before 1.35.0.
  IntColumn get collectionCount => integer().nullable()();
  IntColumn get nonCashPoisha => integer().nullable()();
  IntColumn get nonCashCount => integer().nullable()();

  /// v14: why the server refused this deposit (`details.rule` / `details.reason`, else the error
  /// code, e.g. `DEPOSIT_MUST_BE_ALL`); null unless [syncState] is `failed`.
  TextColumn get failureCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

@DataClassName('CashClosingRow')
class CashClosings extends Table {
  TextColumn get businessDate => text()();
  IntColumn get cashPoisha => integer()();
  IntColumn get mobilePoisha => integer()();
  IntColumn get depositedPoisha => integer()();
  IntColumn get onHandPoisha => integer()();
  DateTimeColumn get confirmedAt => dateTime()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  @override
  Set<Column> get primaryKey => {businessDate};
}

// ── visits / notes / promises / tags ─────────────────────────────────────────
@DataClassName('VisitRow')
class Visits extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  TextColumn get customerId => text()();
  TextColumn get userName => text().nullable()();
  DateTimeColumn get checkInAt => dateTime()();
  DateTimeColumn get checkOutAt => dateTime().nullable()();
  TextColumn get outcome => text()();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  RealColumn get accuracyM => real().nullable()();
  BoolColumn get mock => boolean().withDefault(const Constant(false))();
  IntColumn get distanceToPinM => integer().nullable()();

  /// The server's `pinCheck` (v30, contract 1.96.0, FR-M-143); null until the server sends it.
  TextColumn get pinCheck => text().nullable()();
  TextColumn get photoMediaClientIdsJson => text().withDefault(const Constant('[]'))();
  TextColumn get note => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  /// Recorder's user id from the server; null = recorded on this phone (v4).
  TextColumn get userId => text().nullable()();

  /// Co-work session the visit was made in (v4, contract 1.9.0). Set at save
  /// time by the recorder; cleared when the server could not confirm it
  /// (flag `cowork_invalid`).
  TextColumn get coWorkSessionId => text().nullable()();

  /// Partners (user ids, without the recorder): our estimate at save time,
  /// replaced by the server's `coWork.participantIds` on pull (v4).
  TextColumn get coWorkParticipantIdsJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

@DataClassName('NoteRow')
class Notes extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  TextColumn get customerId => text()();
  TextColumn get authorId => text().nullable()();
  TextColumn get authorName => text().nullable()();
  TextColumn get category => text().withDefault(const Constant('general'))();
  TextColumn get body => text().named('text')();
  TextColumn get voiceMediaClientId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get editableUntil => dateTime().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  @override
  Set<Column> get primaryKey => {clientId};
}

@DataClassName('PromiseRow')
class Promises extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  TextColumn get customerId => text()();
  TextColumn get erpPlanId => text().nullable()();
  TextColumn get promisedDate => text()();
  IntColumn get promisedAmountPoisha => integer()();
  IntColumn get paidTowardsPoisha => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();
  BoolColumn get reminderScheduled => boolean().withDefault(const Constant(false))();

  /// Who made the promise (v12, contract 1.31.0); null = me / not known. A colleague's promise on
  /// a customer assigned to me stays here (it is mine to follow up) and says who made it.
  TextColumn get createdByName => text().nullable()();

  /// Follow-up of a broken promise (v17, contract 1.45.0, FR-M-072): the broken promise's server id (or its
  /// clientId while unsent), and the attempt number in the chain (1 = the first promise).
  TextColumn get followUpOf => text().nullable()();
  /// The server's newest follow-up of this promise that is not cancelled (anyone's, also a colleague's); null = none.
  TextColumn get followUpId => text().nullable()();
  IntColumn get attempt => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {clientId};
}

/// What a colleague of the branch did on a customer (v12, contract 1.31.0): their
/// visits, promises and collections, with their name. Kept apart from the
/// user's own `visits`, `promises` and `collections` so Today totals, cash in
/// hand and "my promises" never count a colleague's work.
@DataClassName('ColleagueActivityRow')
class ColleagueActivities extends Table {
  /// `<kind>:<server id>`.
  TextColumn get id => text()();

  /// `visit` | `promise` | `collection`.
  TextColumn get kind => text()();
  TextColumn get customerId => text()();
  TextColumn get staffId => text()();
  TextColumn get staffName => text().withDefault(const Constant(''))();

  /// Visit check-in, promise created, or collection recorded.
  DateTimeColumn get at => dateTime()();
  TextColumn get outcome => text().nullable()();
  IntColumn get amountPoisha => integer().nullable()();
  TextColumn get method => text().nullable()();
  TextColumn get promisedDate => text().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get note => text().nullable()();

  /// A voided collection: `withdrawn` (by its collector) or `admin` (by the office).
  TextColumn get voidedKind => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TagEventRow')
class TagEvents extends Table {
  TextColumn get clientId => text()();
  TextColumn get customerId => text()();
  TextColumn get previousJson => text()();
  TextColumn get nextJson => text()();
  TextColumn get reasonCode => text()();
  TextColumn get reason => text()();
  DateTimeColumn get at => dateTime()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  @override
  Set<Column> get primaryKey => {clientId};
}

// ── attendance ───────────────────────────────────────────────────────────────
@DataClassName('AttendanceEventRow')
class AttendanceEvents extends Table {
  TextColumn get clientId => text()();

  /// work_in | break_start | break_end | work_out
  TextColumn get type => text()();
  DateTimeColumn get at => dateTime()();
  DateTimeColumn get deviceTime => dateTime()();
  TextColumn get businessDate => text()();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  RealColumn get accuracyM => real().nullable()();
  BoolColumn get mock => boolean().withDefault(const Constant(false))();
  TextColumn get selfieMediaClientId => text().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  @override
  Set<Column> get primaryKey => {clientId};
}

@DataClassName('AttendanceDayRow')
class AttendanceDays extends Table {
  @override
  String get tableName => 'attendance_day';
  TextColumn get businessDate => text()();
  TextColumn get status => text()();
  DateTimeColumn get firstIn => dateTime().nullable()();
  DateTimeColumn get lastOut => dateTime().nullable()();
  IntColumn get breakMin => integer().withDefault(const Constant(0))();
  IntColumn get lateMin => integer().withDefault(const Constant(0))();
  /// Schema 10 (contract 1.25.0): the server's overtime and over-break minutes of the day (FR-M-051).
  IntColumn get overtimeMin => integer().withDefault(const Constant(0))();
  IntColumn get overBreakMin => integer().withDefault(const Constant(0))();
  TextColumn get breaksJson => text().withDefault(const Constant('[]'))();
  /// Schema 23 (contract 1.55.0, FR-ATT-015, FR-M-087): the server's `none` | `small` | `big`; null when the server sent
  /// none (a day stored before 1.55.0), then the app works it out from [lateMin] and the late rules.
  TextColumn get lateKind => text().nullable()();
  /// Schema 23: a big late day is a half duty day (`halfDay`, flag `half_day`).
  BoolColumn get halfDay => boolean().withDefault(const Constant(false))();
  /// Schema 24 (contract 1.60.0, FR-M-093): how much of a present day the server counts (1, 0.5, 0); null when the
  /// server sent none (a day stored before 1.60.0), then the app works it out from the day.
  RealColumn get countedPresent => real().nullable()();
  /// Schema 24: the admin's override `{status, reason, byName, at, halfDay}` as JSON; null when the day has none.
  TextColumn get overrideJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {businessDate};
}

// ── handovers ────────────────────────────────────────────────────────────────
@DataClassName('HandoverRow')
class Handovers extends Table {
  TextColumn get serverId => text()();
  TextColumn get fromUserName => text()();
  TextColumn get toUserId => text()();
  TextColumn get summaryJson => text()();
  TextColumn get reason => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get expiresAt => dateTime().nullable()();

  /// incoming | outgoing
  TextColumn get role => text()();

  @override
  Set<Column> get primaryKey => {serverId};
}

// ── media (core/media) ───────────────────────────────────────────────────────
@DataClassName('MediaQueueRow')
class MediaQueue extends Table {
  @override
  String get tableName => 'media_queue';
  TextColumn get clientId => text()();
  TextColumn get kind => text()();
  TextColumn get localPath => text()();
  TextColumn get sha256 => text()();
  IntColumn get sizeBytes => integer()();
  DateTimeColumn get capturedAt => dateTime()();
  TextColumn get ownerEntity => text()();
  TextColumn get ownerClientId => text()();
  TextColumn get serverMediaId => text().nullable()();
  TextColumn get state => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();
  /// Why the last try failed, as `<step>:<code>` (`presign:VALIDATION_FAILED`, `upload:HTTP_403`, `upload:NETWORK`,
  /// `file:MISSING`, …); null after a success or before the first try (schema 17).
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

// ── sync (core/sync) ─────────────────────────────────────────────────────────
@DataClassName('OutboxRow')
class Outbox extends Table {
  @override
  String get tableName => 'outbox';
  TextColumn get mutationId => text()();
  TextColumn get entity => text()();
  TextColumn get op => text()();
  TextColumn get payloadJson => text()();
  TextColumn get dependsOnJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime()();

  /// pending | sending | done | failed — never deleted while pending/failed.
  TextColumn get state => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();
  TextColumn get result => text().nullable()();
  DateTimeColumn get doneAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {mutationId};
}

@DataClassName('IdMapRow')
class IdMap extends Table {
  @override
  String get tableName => 'id_map';
  TextColumn get clientId => text()();
  TextColumn get entity => text()();
  TextColumn get serverId => text()();

  @override
  Set<Column> get primaryKey => {clientId};
}

@DataClassName('SyncMetaRow')
class SyncMeta extends Table {
  @override
  String get tableName => 'sync_state';
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get pullCursor => text().nullable()();
  DateTimeColumn get lastPullAt => dateTime().nullable()();
  DateTimeColumn get lastPushAt => dateTime().nullable()();
  DateTimeColumn get lastSuccessAt => dateTime().nullable()();
  IntColumn get serverOffsetMs => integer().withDefault(const Constant(0))();
  BoolColumn get bootstrapDone => boolean().withDefault(const Constant(false))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── contact attempts (FR-M-014, contract 1.2.0) ───────────────────────────────
@DataClassName('ContactAttemptRow')
class ContactAttempts extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  TextColumn get customerId => text()();

  /// call | sms | whatsapp
  TextColumn get channel => text()();

  /// Index into the customer's phones — never the number itself.
  IntColumn get phoneIndex => integer().nullable()();

  /// customer | guarantor (schema 6, contract 1.12.0).
  TextColumn get target => text().withDefault(const Constant('customer'))();
  DateTimeColumn get at => dateTime()();

  /// connected | no_answer | busy | switched_off | wrong_number | sent
  TextColumn get outcome => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('queued'))();

  @override
  Set<Column> get primaryKey => {clientId};
}

// ── co-work (feature: cowork, contract 1.9.0) ─────────────────────────────────
/// A co-work session I am invited to or a member of (pull entity
/// `cowork_session`). Server-owned: changed only by online calls and pull.
@DataClassName('CoworkSessionRow')
class CoworkSessions extends Table {
  @override
  String get tableName => 'cowork_sessions';
  TextColumn get id => text()();
  TextColumn get businessDate => text()();

  /// open | ended
  TextColumn get status => text()();
  TextColumn get createdBy => text()();
  TextColumn get note => text().nullable()();

  /// CoworkMember[] as JSON (userId, name, status, invitedBy, invitedAt, respondedAt, leftAt).
  TextColumn get membersJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── location (P2) ────────────────────────────────────────────────────────────
@DataClassName('LocationPointRow')
class LocationQueue extends Table {
  @override
  String get tableName => 'location_queue';
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get t => dateTime()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  RealColumn get acc => real()();
  RealColumn get spd => real().nullable()();
  RealColumn get hdg => real().nullable()();
  RealColumn get alt => real().nullable()();
  TextColumn get act => text().nullable()();
  RealColumn get bat => real().nullable()();
  BoolColumn get chg => boolean().nullable()();
  BoolColumn get mock => boolean().withDefault(const Constant(false))();
}

// ── notices (broadcasts, schema 6, contract 1.12.0) ──────────────────────────
/// Notices from the office (`broadcast` sync entity). "Read" is tapped on
/// the phone and sent as the `broadcast_ack` mutation, so it works offline.
@DataClassName('BroadcastRow')
class Broadcasts extends Table {
  TextColumn get serverId => text()();
  TextColumn get titleBn => text()();
  TextColumn get titleEn => text().nullable()();
  TextColumn get bodyBn => text()();
  TextColumn get bodyEn => text().nullable()();
  BoolColumn get requireAck => boolean().withDefault(const Constant(false))();
  TextColumn get senderName => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  /// When I tapped "read" (or the server's time once it knows).
  DateTimeColumn get ackedAt => dateTime().nullable()();

  /// none | queued | synced | failed
  TextColumn get ackState => text().withDefault(const Constant('none'))();
  TextColumn get ackMutationId => text().nullable()();

  @override
  Set<Column> get primaryKey => {serverId};
}

/// A free-form job the office gave me (master FR-TASK-001..005, contract 1.20.0).
/// Arrives as the `task` sync entity; "the work is done" is stored here at
/// once and sent as the `task_resolve_request` mutation.
@DataClassName('TaskRow')
class Tasks extends Table {
  TextColumn get serverId => text()();
  TextColumn get title => text()();
  TextColumn get note => text().nullable()();

  /// Dhaka business date (YYYY-MM-DD) or null.
  TextColumn get dueDate => text().nullable()();

  /// open | resolve_requested | resolved | cancelled (the server's word).
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get createdByName => text().nullable()();
  TextColumn get branchId => text().nullable()();
  TextColumn get decisionNote => text().nullable()();
  DateTimeColumn get decidedAt => dateTime().nullable()();

  /// History as the server sent it (JSON list of {type, by, at, note}).
  TextColumn get eventsJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  /// When I first opened it (drives the "new" marker).
  DateTimeColumn get seenAt => dateTime().nullable()();

  /// What I wrote with my "done" request, and when. Local until the server confirms.
  TextColumn get resolveNote => text().nullable()();
  DateTimeColumn get resolveRequestedAt => dateTime().nullable()();

  /// none | queued | synced | failed
  TextColumn get resolveState => text().withDefault(const Constant('none'))();
  TextColumn get resolveMutationId => text().nullable()();

  @override
  Set<Column> get primaryKey => {serverId};
}

// ── notifications / settings ─────────────────────────────────────────────────
@DataClassName('NotificationRow')
class Notifications extends Table {
  TextColumn get serverId => text()();
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get dataJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get readAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {serverId};
}

/// The last answer of each admin screen (schema 25, FR-M-098 amended 2026-12-03, ADR-M55): the server's raw JSON,
/// per signed-in user, so an office user sees the last figures at once (with "as of") while the screen asks the
/// server again. Read-only copies of server data: never outbox, collections or media; emptied by `wipeAll` on
/// sign-out and on a different user's sign-in.
@DataClassName('AdminCacheRow')
class AdminCache extends Table {
  @override
  String get tableName => 'admin_cache';
  TextColumn get userId => text()();
  TextColumn get key => text()();
  TextColumn get json => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  /// The server's ETag when it sends one (kept for conditional reads; field-api does not send it yet).
  TextColumn get etag => text().nullable()();

  @override
  Set<Column> get primaryKey => {userId, key};
}

@DataClassName('KvRow')
class KvSettings extends Table {
  TextColumn get key => text()();
  TextColumn get valueJson => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// ── map places (schema 15, contract 1.38.0, master FR-PLC-001..006) ─────────
/// A text marker on the map that everyone of the branch sees (a shop, a
/// mosque...). Made on the phone first (`place` mutation) or received from
/// the server (sync entity `place`). [localId] is the place's own id on this
/// phone: the server id for places that came from the server, the clientId
/// for my own until the server answers. Never deleted while unsent.
@DataClassName('PlaceRow')
class MapPlaces extends Table {
  @override
  String get tableName => 'map_places';

  TextColumn get localId => text()();
  TextColumn get serverId => text().nullable().unique()();

  /// My clientId for a place I made (also the server's `clientId`).
  TextColumn get clientId => text().nullable()();
  TextColumn get branchId => text().nullable()();
  TextColumn get name => text()();

  /// shop | market | mosque | school | bank | hospital | bus_stop | office | landmark | other
  TextColumn get icon => text()();
  TextColumn get note => text().nullable()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  IntColumn get version => integer().withDefault(const Constant(0))();
  TextColumn get createdById => text().nullable()();
  TextColumn get createdByName => text().nullable()();

  /// The server's open move request (PlacePendingMove JSON) or null.
  TextColumn get pendingMoveJson => text().nullable()();

  /// The server's latest approve/reject (PlaceMoveDecision JSON) or null.
  TextColumn get lastDecisionJson => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  /// My create: synced | queued | failed.
  TextColumn get createState => text().withDefault(const Constant('synced'))();
  TextColumn get createMutationId => text().nullable()();

  /// My last change of name / icon / note: none | queued | failed.
  TextColumn get editState => text().withDefault(const Constant('none'))();
  TextColumn get editMutationId => text().nullable()();

  /// My move request: none | queued | sent | failed (the server's `pendingMove` takes over once sent).
  /// `moved` (ADR-M30): an office user's direct move waits to be sent; moveLat/moveLng then hold the server's
  /// point to go back to if it is refused (failed).
  TextColumn get moveState => text().withDefault(const Constant('none'))();
  TextColumn get moveMutationId => text().nullable()();
  RealColumn get moveLat => real().nullable()();
  RealColumn get moveLng => real().nullable()();
  TextColumn get moveReason => text().nullable()();

  /// Problem code of a refused create / edit / move (shown on the place).
  TextColumn get errorCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// A possible customer (prospect) a staff member noted in the field (v17, contract 1.45.0, FR-M-073). Mine are
/// saved here at once (`client_id` = my clientId) and sent as the `prospect` mutation; the server sends mine
/// (and, when it decides so, others') on the change feed. Never deleted while unsent.
@DataClassName('ProspectRow')
class Prospects extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  TextColumn get name => text()();
  /// JSON list of phone numbers as typed (normalized to 01XXXXXXXXX).
  TextColumn get phonesJson => text().withDefault(const Constant('[]'))();
  TextColumn get address => text().nullable()();
  TextColumn get note => text().nullable()();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  RealColumn get accuracyM => real().nullable()();
  /// The server's status (`new` until the office acts; unknown values kept as sent).
  TextColumn get status => text().withDefault(const Constant('new'))();
  TextColumn get createdById => text().nullable()();
  TextColumn get createdByName => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  /// `queued` (not on the server yet), `synced`, `failed` (refused; kept, shown in Problems).
  TextColumn get syncState => text().withDefault(const Constant('queued'))();
  /// An edit of mine not yet sent: `queued`; refused: `failed`; else `none`.
  TextColumn get editState => text().withDefault(const Constant('none'))();
  TextColumn get errorCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

// ── staff requests (schema 18, FR-M-075, contract 1.48.0) ───────────────────
/// Something a staff member reports, tells or asks the office (a request, report, information or complaint):
/// `normal` goes to the area manager, `important` to the super admin. Mine are made on the phone first (`request`
/// mutation, [clientId] = my UUIDv7); those the office forwarded or assigned to me arrive on the pull (entity
/// `request`, [clientId] = the maker's clientId or the server id). The office's steps (forward, assign, comment,
/// resolve, reopen) come as the server's timeline in [eventsJson]. Never deleted while mine is unsent.
@DataClassName('StaffRequestRow')
class StaffRequests extends Table {
  TextColumn get clientId => text()();
  TextColumn get serverId => text().nullable()();
  /// `request`, `report`, `inform`, `complaint` (unknown kept as sent).
  TextColumn get type => text()();
  /// `normal` (area manager) or `important` (super admin).
  TextColumn get priority => text().withDefault(const Constant('normal'))();
  TextColumn get title => text()();
  /// The request's `body` (1.48.0).
  TextColumn get details => text().withDefault(const Constant(''))();
  TextColumn get customerId => text().nullable()();
  TextColumn get customerName => text().nullable()();
  /// The server's status (`open` until the server says otherwise; unknown kept as sent).
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get createdById => text().nullable()();
  TextColumn get createdByName => text().nullable()();
  /// Who holds it now (the server's assignee); null = the office of its priority.
  TextColumn get assigneeId => text().nullable()();
  TextColumn get assigneeName => text().nullable()();
  /// Where it waits now (1.48.0 `currentQueue`: `area_manager`, `super_admin`, `assignee`) and the queue responsible
  /// for it (`level`).
  TextColumn get currentQueue => text().nullable()();
  TextColumn get level => text().nullable()();
  /// Server media ids of its photos (photos still on this phone are in `media_queue`, owner `request`).
  TextColumn get photoIdsJson => text().withDefault(const Constant('[]'))();
  /// The server's `timeline` as sent (created, comment, forwarded, assigned, status_changed, resolved, reopened, closed).
  TextColumn get eventsJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  /// When I last opened it (local only): a newer change by someone else is shown as an alert.
  DateTimeColumn get seenAt => dateTime().nullable()();
  /// `queued` (mine, not on the server yet), `synced`, `failed` (refused; kept and shown).
  TextColumn get syncState => text().withDefault(const Constant('queued'))();
  TextColumn get errorCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

/// A comment I wrote on a request (`request_comment` mutation, offline-first). Shown in the timeline until the
/// server's timeline holds a comment with the same clientId. Never deleted while unsent.
@DataClassName('RequestCommentRow')
class RequestComments extends Table {
  TextColumn get clientId => text()();
  /// The request's local key (`staff_requests.client_id`).
  TextColumn get requestClientId => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  /// `queued`, `synced`, `failed`.
  TextColumn get syncState => text().withDefault(const Constant('queued'))();
  TextColumn get errorCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

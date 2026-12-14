/// Public barrel of the `customers` feature. Other features import ONLY
/// this file (fos_lints `feature_boundary`).
library;

export 'manifest.dart';
export 'src/customer_providers.dart'
    show customerRepositoryProvider, customerFilterProvider, customerKindFilterProvider, promiseMakersProvider, myCustomerUserIdProvider, homeScopeUserIdProvider, multiBranchProvider, allCustomersProvider, branchCustomersProvider, customerProvider, customerPlansProvider, plansPaidTodayProvider, todayPrioritiesProvider, todayProvider, currentFixProvider, distancesAllowedProvider, selectedBranchIdProvider, branchListProvider, promiseScopeCustomersProvider, brokenPromiseCustomersProvider, brokenPromiseCountProvider, workMarksFor;
export 'src/data/customer_repository.dart' show CustomerRepository, PlanWithSchedule, finishLeavingCustomers;
export 'src/domain/bad_tag.dart' show BadTag, BadTagSource, tagKindOf, tagKindForChoice, tagKindForReason, badTagOf, runawayStands;
export 'src/domain/customer.dart' show Customer, TodayPriorities, CustomerFilter, InvoiceKind, InvoiceKinds, prioritize, matchesFilter, matchesKind, inBranch, SearchQuery;
export 'src/presentation/customer_detail_screen.dart' show CustomerDetailScreen, launchNavigate, launchCall;
export 'src/presentation/customer_list_screen.dart' show CustomerListScreen, filterLabel;
export 'src/presentation/customer_tile.dart' show CustomerTile;
export 'src/presentation/distance_hint.dart' show DistanceOffDutyHint;
export 'src/presentation/customer_work_row.dart' show CustomerWorkRow, OpenDetailsArrow;
export 'src/presentation/invoice_kind_label.dart' show InvoiceKindLabel;
export 'src/pin_correction.dart' show openPinCorrection, submitLocationProposal;
export 'src/presentation/map_pin_screen.dart' show MapPinScreen;
export 'src/domain/phones.dart' show normalizeMobile;
export 'src/domain/secondary_address.dart' show AddressChange, SecondaryAddress, SecondaryAddressPending;
export 'src/secondary_address_service.dart' show applyAddressAnswer;
export 'src/presentation/secondary_address_ui.dart' show addressChangeKindLabel;
export 'src/domain/promise_cycle.dart' show PersonRef, PromiseCycle, PromiseCycleLatest, PromiseMonth, PromiseState, PromiseMarker, promiseMarkerOf;
export 'src/domain/work_marks.dart' show WorkMarks;
export 'src/presentation/promise_cycle_mark.dart' show PromiseCycleMark, PromiseMarkerChip, promiseMarkerText, promiseMarkerStyle, promiseMarkerIcon;
export 'src/new_assignments.dart' show newlyAssignedProvider, newlyAssignedOf, newAssignmentDays, NewAssignmentsBanner;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Icons, Localizations;

import '../../core/feature/feature_manifest.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/providers.dart';
import '../../core/settings/ui_prefs.dart';
import '../../core/sync/sync_handlers.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth.dart' show sessionProvider;
import 'src/contact_attempts.dart';
import 'src/phone_numbers.dart';
import 'src/new_assignments.dart';
import 'src/pin_correction.dart';
import 'src/secondary_address_service.dart';
import 'src/work_log.dart';
import 'src/data/customer_repository.dart';
import 'src/domain/customer.dart' show CustomerFilter;
import 'src/presentation/customer_detail_screen.dart';
import 'src/presentation/customer_list_screen.dart' show CustomerListScreen;
import 'src/presentation/map_pin_screen.dart';
import 'src/presentation/secondary_address_ui.dart';

/// Customers: list, search, filters, detail, plans, schedule, ERP payments
/// (FR-CUS-001…008, 010). Read-only mirror of the ERP via field-api.
FeatureManifest customersManifest(SyncHandlerRegistry Function() registry) => FeatureManifest(
      name: 'customers',
      flag: 'module.customers',
      permissions: const [Perm.customerView, Perm.customerLocationPropose, Perm.customerPhoneManage, Perm.customerAddressRequest, Perm.customerAddressManage, Perm.customerPhoneChange],
      routes: [
        // The list filtered to my customers: what a `customer.assigned` tap and the Home line open.
        GoRoute(path: newAssignmentsRoute, builder: (_, _) => const NewAssignmentsScreen()),
        // Opened by notifications of builds before FR-M-121: still the list of my customers.
        GoRoute(path: '/customers-mine', builder: (_, _) => const CustomerListScreen(initialFilter: CustomerFilter.mine)),
        GoRoute(path: '/customers/:id/address-history', builder: (_, s) => AddressHistoryScreen(customerId: s.pathParameters['id']!)),
        GoRoute(path: '/customers/:id/pin', builder: (_, s) => MapPinScreen(customerId: s.pathParameters['id']!)),
        GoRoute(path: '/customers/:id', builder: (_, s) => CustomerDetailScreen(customerId: s.pathParameters['id']!, initialAction: s.uri.queryParameters['action'])),
      ],
      pullHandlers: [CustomerPullHandler(registry), ContactAttemptPullHandler(), LocationProposalPullHandler()],
      pushHandlers: [ContactAttemptPushHandler(), LocationProposalPushHandler(), CustomerPhonePushHandler(), SecondaryAddressPushHandler()],
      pushMessages: const [
        PushMessageDef(id: addressDecidedType, handle: handleAddressDecidedPush, openRoute: addressDecidedRoute),
        PushMessageDef(id: customerAssignedType, handle: handleCustomerAssignedPush, openRoute: customerAssignedRoute),
      ],
      // Not an alert: it sits after the quick actions, one slim line, and is hidden when nothing was assigned lately.
      todayCards: [TodayCardDef(id: 'new-assignments', order: 8, permission: Perm.customerView, builder: (_) => const NewAssignmentsTodayCard())],
      customerActions: [
        CustomerActionDef(
          id: 'pin',
          order: 90,
          permission: Perm.customerLocationPropose,
          icon: Icons.edit_location_alt_rounded,
          label: (c) => AppLocalizations.of(c).actionCorrectLocation,
          onTap: (c, ref, x) => openPinCorrection(c, x.customerId),
        ),
      ],
      workLogSources: const [
        WorkLogSourceDef(id: 'pins', watch: watchPinWorkLog),
        WorkLogSourceDef(id: 'calls', watch: watchCallWorkLog),
      ],
      timelineSources: [
        TimelineSourceDef(
          id: 'pins',
          watch: (context, ref, id) {
            final lang = Localizations.localeOf(context).languageCode;
            return watchPinTimeline(ref.read(databaseProvider), AppLocalizations.of(context), ref.read(fmtProvider), id, ref.read(sessionProvider).user?.name.of(lang));
          },
        ),
        TimelineSourceDef(
          id: 'contact-attempts',
          watch: (context, ref, id) {
            final l = AppLocalizations.of(context);
            return watchContactAttempts(ref.read(databaseProvider), id).map((rows) {
              final f = ref.read(fmtProvider);
              return [
                for (final a in rows)
                  TimelineEntry(
                    at: a.at,
                    icon: callOutcomeIcon(a.outcome),
                    title: a.target == 'guarantor' ? l.timelineGuarantorCall(callOutcomeLabel(l, a.outcome ?? '')) : l.timelineCall(callOutcomeLabel(l, a.outcome ?? '')),
                    subtitle: f.dateTime(a.at),
                  ),
              ];
            });
          },
        ),
      ],
    );

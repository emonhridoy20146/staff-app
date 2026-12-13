import 'dart:convert';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/colleague_activity.dart' show savedUserId;
import '../../../core/notifications/push_sync.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import 'customer_providers.dart';
import 'domain/customer.dart';
import 'presentation/customer_work_row.dart';

/// "New assignments" (field-api 1.78.0, FR-ASG-006, FR-M-104).
///
/// The customer payload carries no assignment date, so the phone notes it itself: when a pull gives a customer
/// whose assignee is now me and was not before, [noteAssignment] saves the time under `assigned_to_me/<customerId>`
/// in `kv_settings` (no schema change). Home lists those still assigned to me within [newAssignmentDays] days.
/// A first download (bootstrap) is not an assignment, so nothing is noted until it is done. Read-only helper data:
/// nothing here is unsynced work, and the keys are emptied only by sign-out like other `kv_settings`.
const newAssignmentDays = 7;
const _prefix = 'assigned_to_me/';

/// Called by the customer pull handler for every pulled customer. [existing] is the row before this pull.
Future<void> noteAssignment(AppDatabase db, {required String customerId, required CustomerRow? existing, required String? after}) async {
  if (after == null || existing?.assigneeId == after) return;
  final me = await savedUserId(db);
  if (me == null || after != me) return;
  if (existing == null && !((await db.select(db.syncMeta).getSingleOrNull())?.bootstrapDone ?? false)) return;
  await db.kvSet('$_prefix$customerId', jsonEncode(DateTime.now().toUtc().toIso8601String()));
}

/// Customers assigned to [me] within the last [days] days, newest assignment first.
List<Customer> newlyAssignedOf(List<Customer> all, Map<String, DateTime> since, {required String? me, required DateTime now, int days = newAssignmentDays}) {
  if (me == null) return const [];
  final from = now.subtract(Duration(days: days));
  final mine = [
    for (final c in all)
      if (c.row.assigneeId == me && (since[c.id]?.isAfter(from) ?? false)) c,
  ]..sort((a, b) => since[b.id]!.compareTo(since[a.id]!));
  return mine;
}

final _sinceProvider = StreamProvider<Map<String, DateTime>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.kvSettings)..where((t) => t.key.like('$_prefix%'))).watch().map((rows) {
    final out = <String, DateTime>{};
    for (final r in rows) {
      final at = DateTime.tryParse(jsonDecode(r.valueJson) as String? ?? '');
      if (at != null) out[r.key.substring(_prefix.length)] = at;
    }
    return out;
  });
});

final newlyAssignedProvider = Provider<List<Customer>>((ref) => newlyAssignedOf(
      ref.watch(allCustomersProvider).value ?? const [],
      ref.watch(_sinceProvider).value ?? const {},
      me: ref.watch(myCustomerUserIdProvider),
      now: ref.watch(clockProvider).nowUtc(),
    ));

/// Home: one slim line, after the quick actions (it is not an alert, so it never pushes the rest down). Hidden at zero.
class NewAssignmentsTodayCard extends ConsumerWidget {
  const NewAssignmentsTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fresh = ref.watch(newlyAssignedProvider);
    return NewAssignmentsBanner(
      count: fresh.length,
      countText: ref.watch(fmtProvider).num(fresh.length),
      onTap: () => context.push(fresh.length == 1 ? '/customers/${fresh.first.id}' : newAssignmentsRoute),
    );
  }
}

/// The screen a tap opens (also a notification tap): exactly the customers "N new" counts (FR-M-121). It used to
/// open every customer assigned to me, sorted by days overdue, with nothing to tell the new ones apart, and it
/// left the Customers tab on "Mine".
const newAssignmentsRoute = '/customers-new';

/// The newly assigned customers, newest assignment first, each with when it was noted.
class NewAssignmentsScreen extends ConsumerWidget {
  const NewAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final fresh = ref.watch(newlyAssignedProvider);
    final since = ref.watch(_sinceProvider).value ?? const <String, DateTime>{};
    return Scaffold(
      appBar: AppBar(title: Text(l.newAssignmentsTitle)),
      body: fresh.isEmpty
          ? EmptyState(icon: Icons.person_add_alt_1_rounded, title: l.newAssignmentsEmpty, body: '')
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: Space.s32),
              itemCount: fresh.length + 1,
              separatorBuilder: (_, i) => i == 0 ? const SizedBox.shrink() : const Divider(indent: Space.s16, endIndent: Space.s16, height: 1),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(Space.screen, Space.s12, Space.screen, Space.s8),
                    child: Text(l.todayNewAssigned(f.num(fresh.length)), style: Theme.of(context).textTheme.bodyMedium),
                  );
                }
                final c = fresh[i - 1];
                final at = since[c.id];
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  CustomerWorkRow(
                    key: ValueKey('new-assignment-${c.id}'),
                    customer: c,
                    listDetails: true,
                    onTap: () => context.push('/customers/${c.id}'),
                    action: const OpenDetailsArrow(),
                  ),
                  if (at != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
                      child: Text(l.newAssignmentsSince(f.dateTime(at)), style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ),
                ]);
              },
            ),
    );
  }
}

class NewAssignmentsBanner extends StatelessWidget {
  const NewAssignmentsBanner({super.key, required this.count, required this.countText, this.onTap});
  final int count;

  /// [count] in the user's digits.
  final String countText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return InfoBanner(
      key: const Key('new-assignments'),
      icon: Icons.person_add_alt_1_rounded,
      text: l.todayNewAssigned(countText),
      onTap: onTap,
    );
  }
}

// ── push `customer.assigned` (field-api 1.78.0) ──────────────────────────────

/// `{type, count, customerIds}`: ids are the first 20, comma-joined. The phone also gets a `sync` push at once.
const customerAssignedType = 'customer.assigned';

/// Pull now, so the customers are on the phone when the tap opens them.
bool handleCustomerAssignedPush(Ref ref, Map<String, dynamic> data) {
  if (data['type'] != customerAssignedType) return false;
  ref.read(pushSyncTriggerProvider).handle(const {'type': 'sync'});
  return true;
}

/// One customer: that customer; several: the list of my customers.
String? customerAssignedRoute(Map<String, dynamic> data) {
  if (data['type'] != customerAssignedType) return null;
  final ids = [for (final s in '${data['customerIds'] ?? ''}'.split(',')) if (s.trim().isNotEmpty) s.trim()];
  final count = int.tryParse('${data['count'] ?? ''}') ?? ids.length;
  return count == 1 && ids.length == 1 ? '/customers/${ids.first}' : newAssignmentsRoute;
}

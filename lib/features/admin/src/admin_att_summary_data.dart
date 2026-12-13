import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import 'admin_att_summary_domain.dart';
import 'admin_data.dart';
import 'admin_domain.dart';

/// A branch's attendance month (FR-M-137): read online only like the rest of the Admin tab (ADR-M55, an ADR-M08
/// exception), kept in `admin_cache` as the server's answer so the screen opens at once with "as of".

/// The rows of one month (`YYYY-MM`) for the branch picked in the top bar (all in scope when none).
final adminAttSummaryProvider = StreamProvider.autoDispose.family<AdminResult<List<AttSummaryRow>>, String>((ref, month) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<List<AttSummaryRow>>(
    ref,
    'attsummary.$branch.$month',
    (api, _) => api.attendanceSummary(month: month, branchId: branch),
    (raw) => [for (final j in ((raw as Json?)?['items'] as List?) ?? const []) if (j is Json) AttSummaryRow.fromJson(j)],
  );
});

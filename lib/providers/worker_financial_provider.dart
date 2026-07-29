import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/settlement_read_only_data_source.dart';
import 'package:aks_workertrack/features/advances/presentation/providers/advance_provider.dart';
import 'package:aks_workertrack/features/wages/presentation/providers/wage_provider.dart';
import 'package:aks_workertrack/models/worker_financial_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _settlementReadOnlyProvider = Provider<SettlementReadOnlyDataSource>((ref) {
  return SettlementReadOnlyDataSource(AppDatabase.instance);
});

/// Combines wages earned (attendance x daily wage), advances given, and
/// settlement payments made, into the single financial snapshot the spec
/// calls the most important number for the contractor.
final workerFinancialSummaryProvider = FutureProvider.autoDispose.family<WorkerFinancialSummary, int>((ref, workerId) async {
  final results = await Future.wait(<Future<double>>[
    ref.watch(wageRepositoryProvider).getWorkerEarnedTotal(workerId),
    ref.watch(advanceRepositoryProvider).getTotalAdvances(workerId),
    ref.watch(_settlementReadOnlyProvider).getTotalSettled(workerId),
  ]);

  return WorkerFinancialSummary(
    totalEarned: results[0],
    totalAdvances: results[1],
    totalSettled: results[2],
  );
});

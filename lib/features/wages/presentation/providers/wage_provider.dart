import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/wage_local_data_source.dart';
import 'package:aks_workertrack/models/wage.dart';
import 'package:aks_workertrack/repositories/wage_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final wageRepositoryProvider = Provider<WageRepository>((ref) {
  return WageRepository(WageLocalDataSource(AppDatabase.instance));
});

/// The selected month for the Wages page, stored as the 1st of that month.
class SelectedWageMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void setMonth(DateTime month) => state = DateTime(month.year, month.month, 1);

  void previousMonth() => state = DateTime(state.year, state.month - 1, 1);

  void nextMonth() => state = DateTime(state.year, state.month + 1, 1);
}

final selectedWageMonthProvider = NotifierProvider<SelectedWageMonthNotifier, DateTime>(
  SelectedWageMonthNotifier.new,
);

final monthlyWageSummaryProvider = FutureProvider.autoDispose<List<WorkerWageSummary>>((ref) {
  final WageRepository repository = ref.watch(wageRepositoryProvider);
  final DateTime monthStart = ref.watch(selectedWageMonthProvider);
  final DateTime monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0);
  return repository.getWageSummary(from: monthStart, to: monthEnd);
});

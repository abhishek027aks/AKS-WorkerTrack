import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/work_entry_local_data_source.dart';
import 'package:aks_workertrack/models/work_entry.dart';
import 'package:aks_workertrack/repositories/work_entry_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final workEntryRepositoryProvider = Provider<WorkEntryRepository>((ref) {
  return WorkEntryRepository(WorkEntryLocalDataSource(AppDatabase.instance));
});

class WorkEntryState {
  const WorkEntryState({
    this.entries = const <WorkEntryWithNames>[],
    this.workerFilter,
    this.siteFilter,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<WorkEntryWithNames> entries;
  final int? workerFilter;
  final int? siteFilter;
  final bool isLoading;
  final String? errorMessage;

  double get totalValue => entries.fold<double>(0, (sum, e) => sum + e.workValue);

  WorkEntryState copyWith({
    List<WorkEntryWithNames>? entries,
    int? workerFilter,
    bool clearWorkerFilter = false,
    int? siteFilter,
    bool clearSiteFilter = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkEntryState(
      entries: entries ?? this.entries,
      workerFilter: clearWorkerFilter ? null : (workerFilter ?? this.workerFilter),
      siteFilter: clearSiteFilter ? null : (siteFilter ?? this.siteFilter),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final workEntryProvider = NotifierProvider<WorkEntryNotifier, WorkEntryState>(WorkEntryNotifier.new);

class WorkEntryNotifier extends Notifier<WorkEntryState> {
  late final WorkEntryRepository _repository;

  @override
  WorkEntryState build() {
    _repository = ref.read(workEntryRepositoryProvider);
    Future.microtask(refresh);
    return const WorkEntryState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final List<WorkEntryWithNames> entries = await _repository.getEntries(
        workerId: state.workerFilter,
        siteId: state.siteFilter,
      );
      state = state.copyWith(entries: entries, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, errorMessage: 'Could not load work entries.');
    }
  }

  Future<void> filterByWorker(int? workerId) async {
    state = state.copyWith(workerFilter: workerId, clearWorkerFilter: workerId == null);
    await refresh();
  }

  Future<void> filterBySite(int? siteId) async {
    state = state.copyWith(siteFilter: siteId, clearSiteFilter: siteId == null);
    await refresh();
  }

  Future<bool> addEntry(WorkEntryInput input) async {
    try {
      await _repository.addEntry(input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not save work entry.');
      return false;
    }
  }

  Future<bool> updateEntry(int id, WorkEntryInput input) async {
    try {
      await _repository.updateEntry(id, input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not update work entry.');
      return false;
    }
  }

  Future<bool> deleteEntry(int id) async {
    try {
      await _repository.deleteEntry(id);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not delete work entry.');
      return false;
    }
  }
}

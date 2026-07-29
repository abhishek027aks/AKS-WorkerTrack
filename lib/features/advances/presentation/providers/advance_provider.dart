import 'package:aks_workertrack/database/advance_local_data_source.dart';
import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/advance.dart';
import 'package:aks_workertrack/repositories/advance_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final advanceRepositoryProvider = Provider<AdvanceRepository>((ref) {
  return AdvanceRepository(AdvanceLocalDataSource(AppDatabase.instance));
});

class AdvanceState {
  const AdvanceState({
    this.advances = const <AdvanceWithWorker>[],
    this.workerFilter,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<AdvanceWithWorker> advances;
  final int? workerFilter;
  final bool isLoading;
  final String? errorMessage;

  double get total => advances.fold<double>(0, (sum, a) => sum + a.amount);

  AdvanceState copyWith({
    List<AdvanceWithWorker>? advances,
    int? workerFilter,
    bool clearWorkerFilter = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AdvanceState(
      advances: advances ?? this.advances,
      workerFilter: clearWorkerFilter ? null : (workerFilter ?? this.workerFilter),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final advanceProvider = NotifierProvider<AdvanceNotifier, AdvanceState>(AdvanceNotifier.new);

class AdvanceNotifier extends Notifier<AdvanceState> {
  late final AdvanceRepository _repository;

  @override
  AdvanceState build() {
    _repository = ref.read(advanceRepositoryProvider);
    Future.microtask(refresh);
    return const AdvanceState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final List<AdvanceWithWorker> advances = await _repository.getAdvances(workerId: state.workerFilter);
      state = state.copyWith(advances: advances, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, errorMessage: 'Could not load advances.');
    }
  }

  Future<void> filterByWorker(int? workerId) async {
    state = state.copyWith(workerFilter: workerId, clearWorkerFilter: workerId == null);
    await refresh();
  }

  Future<bool> addAdvance(AdvanceInput input) async {
    try {
      await _repository.addAdvance(input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not save advance.');
      return false;
    }
  }

  Future<bool> updateAdvance(int id, AdvanceInput input) async {
    try {
      await _repository.updateAdvance(id, input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not update advance.');
      return false;
    }
  }

  Future<bool> deleteAdvance(int id) async {
    try {
      await _repository.deleteAdvance(id);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not delete advance.');
      return false;
    }
  }
}

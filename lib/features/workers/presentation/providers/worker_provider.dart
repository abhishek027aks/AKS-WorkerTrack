import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aks_workertrack/exceptions/worker_exceptions.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/repositories/worker_repository.dart';

/// ---------------------------------------------------------------------------
/// Worker State
/// ---------------------------------------------------------------------------

class WorkerState {
  const WorkerState({
    this.workers = const [],
    this.filter = const WorkerFilter(),
    this.isLoading = false,
    this.errorMessage,
    this.selectedWorkerIds = const {},
  });

  final List<Worker> workers;
  final WorkerFilter filter;
  final bool isLoading;
  final String? errorMessage;

  // Selection State (int IDs)
  final Set<int> selectedWorkerIds;

  bool get isSelectionMode => selectedWorkerIds.isNotEmpty;
  int get selectedCount => selectedWorkerIds.length;

  WorkerState copyWith({
    List<Worker>? workers,
    WorkerFilter? filter,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    Set<int>? selectedWorkerIds,
  }) {
    return WorkerState(
      workers: workers ?? this.workers,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      errorMessage:
          clearError ? null : (errorMessage ?? this.errorMessage),
      selectedWorkerIds: selectedWorkerIds ?? this.selectedWorkerIds,
    );
  }
}

/// ---------------------------------------------------------------------------
/// Worker Provider
/// ---------------------------------------------------------------------------

final workerProvider = NotifierProvider<WorkerNotifier, WorkerState>(
  WorkerNotifier.new,
);

class WorkerNotifier extends Notifier<WorkerState> {
  late final WorkerRepository _repository;

  @override
  WorkerState build() {
    _repository = ref.read(workerRepositoryProvider);

    Future.microtask(loadWorkers);

    return const WorkerState();
  }

  // ---------------------------------------------------------------------------
  // Load, Refresh, Search & Filter
  // ---------------------------------------------------------------------------

  Future<void> loadWorkers() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final workers = await _repository.getWorkers(state.filter);
      final validIds = workers.map((e) => e.id).toSet();

      state = state.copyWith(
        workers: workers,
        isLoading: false,
        // Selection Cleanup: Filter out non-existent IDs after dynamic list updates
        selectedWorkerIds: state.selectedWorkerIds.intersection(validIds),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
    }
  }

  Future<void> refresh() async {
    await loadWorkers();
  }

  Future<void> search(String query) async {
    state = state.copyWith(
      filter: state.filter.copyWith(query: query),
    );
    await loadWorkers();
  }

  Future<void> updateFilter(WorkerFilter filter) async {
    state = state.copyWith(filter: filter);
    await loadWorkers();
  }

  Future<void> updateStatusFilter(Set<WorkerStatus> statuses) async {
    state = state.copyWith(
      filter: state.filter.copyWith(statuses: statuses),
    );
    await loadWorkers();
  }

  Future<void> clearFilters() async {
    state = state.copyWith(filter: const WorkerFilter());
    await loadWorkers();
  }

  Future<int> countWorkers() {
    return _repository.countWorkers(filter: state.filter);
  }

  // ---------------------------------------------------------------------------
  // CRUD Operations
  // ---------------------------------------------------------------------------

  Future<bool> addWorker(WorkerInput input) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.addWorker(input);
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  Future<bool> updateWorker(Worker worker, WorkerInput input) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.updateWorker(worker, input);
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  Future<bool> archiveWorker(int id) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.archiveWorker(id);
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  Future<bool> restoreWorker(int id) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.restoreWorker(id);
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  Future<bool> deleteWorker(Worker worker) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.deleteWorker(worker);
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Selection State Management
  // ---------------------------------------------------------------------------

  void toggleSelection(int workerId) {
    final currentSelection = Set<int>.from(state.selectedWorkerIds);
    if (currentSelection.contains(workerId)) {
      currentSelection.remove(workerId);
    } else {
      currentSelection.add(workerId);
    }
    state = state.copyWith(selectedWorkerIds: currentSelection);
  }

  void selectAll() {
    final allIds = state.workers.map((w) => w.id).toSet();
    state = state.copyWith(selectedWorkerIds: allIds);
  }

  void clearSelection() {
    state = state.copyWith(selectedWorkerIds: const {});
  }

  // ---------------------------------------------------------------------------
  // Batch Operations
  // ---------------------------------------------------------------------------

  Future<bool> batchArchive() async {
    if (state.selectedWorkerIds.isEmpty) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.archiveWorkers(
        state.selectedWorkerIds.toList(),
      );
      clearSelection();
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  Future<bool> batchRestore() async {
    if (state.selectedWorkerIds.isEmpty) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.restoreWorkers(
        state.selectedWorkerIds.toList(),
      );
      clearSelection();
      await loadWorkers();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _mapErrorToUserMessage(e),
      );
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Private Helper Methods
  // ---------------------------------------------------------------------------

  String _mapErrorToUserMessage(Object error) {
    if (error is DuplicateMobileException) {
      return 'Is mobile number se worker pehle se registered hai.';
    } else if (error is DuplicateAadhaarException) {
      return 'Is identity document number se worker pehle se registered hai.';
    } else if (error is WorkerNotFoundException) {
      return 'Worker nahi mila.';
    }

    return 'Kuchh galat ho gaya. Kripya dubara koshish karein. (${error.toString()})';
  }
}
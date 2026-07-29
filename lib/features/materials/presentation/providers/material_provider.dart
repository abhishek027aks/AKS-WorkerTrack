import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/material_local_data_source.dart';
import 'package:aks_workertrack/models/material_issue.dart';
import 'package:aks_workertrack/repositories/material_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final materialRepositoryProvider = Provider<MaterialRepository>((ref) {
  return MaterialRepository(MaterialLocalDataSource(AppDatabase.instance));
});

class MaterialIssueState {
  const MaterialIssueState({
    this.issues = const <MaterialIssueWithNames>[],
    this.siteFilter,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<MaterialIssueWithNames> issues;
  final int? siteFilter;
  final bool isLoading;
  final String? errorMessage;

  MaterialIssueState copyWith({
    List<MaterialIssueWithNames>? issues,
    int? siteFilter,
    bool clearSiteFilter = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MaterialIssueState(
      issues: issues ?? this.issues,
      siteFilter: clearSiteFilter ? null : (siteFilter ?? this.siteFilter),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final materialProvider = NotifierProvider<MaterialNotifier, MaterialIssueState>(MaterialNotifier.new);

class MaterialNotifier extends Notifier<MaterialIssueState> {
  late final MaterialRepository _repository;

  @override
  MaterialIssueState build() {
    _repository = ref.read(materialRepositoryProvider);
    Future.microtask(refresh);
    return const MaterialIssueState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final List<MaterialIssueWithNames> issues = await _repository.getIssues(siteId: state.siteFilter);
      state = state.copyWith(issues: issues, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, errorMessage: 'Could not load materials.');
    }
  }

  Future<void> filterBySite(int? siteId) async {
    state = state.copyWith(siteFilter: siteId, clearSiteFilter: siteId == null);
    await refresh();
  }

  Future<bool> addIssue(MaterialIssueInput input) async {
    try {
      await _repository.addIssue(input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not save material entry.');
      return false;
    }
  }

  Future<bool> updateIssue(int id, MaterialIssueInput input) async {
    try {
      await _repository.updateIssue(id, input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not update material entry.');
      return false;
    }
  }

  Future<bool> deleteIssue(int id) async {
    try {
      await _repository.deleteIssue(id);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not delete material entry.');
      return false;
    }
  }

  Future<bool> markReturned(int id) async {
    try {
      await _repository.markReturned(id, DateTime.now());
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not update status.');
      return false;
    }
  }
}

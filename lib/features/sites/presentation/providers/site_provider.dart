import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/site_local_data_source.dart';
import 'package:aks_workertrack/models/site.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/repositories/site_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final siteRepositoryProvider = Provider<SiteRepository>((ref) {
  return SiteRepository(SiteLocalDataSource(AppDatabase.instance));
});

class SiteState {
  const SiteState({
    this.sites = const <SiteWithWorkerCount>[],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<SiteWithWorkerCount> sites;
  final bool isLoading;
  final String? errorMessage;

  SiteState copyWith({
    List<SiteWithWorkerCount>? sites,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SiteState(
      sites: sites ?? this.sites,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final siteProvider = NotifierProvider<SiteNotifier, SiteState>(SiteNotifier.new);

class SiteNotifier extends Notifier<SiteState> {
  late final SiteRepository _repository;

  @override
  SiteState build() {
    _repository = ref.read(siteRepositoryProvider);
    Future.microtask(refresh);
    return const SiteState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final List<SiteWithWorkerCount> sites = await _repository.getSites();
      state = state.copyWith(sites: sites, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, errorMessage: 'Could not load sites.');
    }
  }

  Future<bool> addSite(SiteInput input) async {
    try {
      await _repository.addSite(input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not save site.');
      return false;
    }
  }

  Future<bool> updateSite(int id, SiteInput input) async {
    try {
      await _repository.updateSite(id, input);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not update site.');
      return false;
    }
  }

  Future<bool> deleteSite(int id) async {
    try {
      await _repository.deleteSite(id);
      await refresh();
      return true;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Could not delete site.');
      return false;
    }
  }
}

// --- Worker assignment for a single site (used by the "Assign Workers" dialog) ---

final siteAssignedWorkersProvider = FutureProvider.autoDispose.family<List<Worker>, int>((ref, siteId) {
  final SiteRepository repository = ref.watch(siteRepositoryProvider);
  return repository.getAssignedWorkers(siteId);
});

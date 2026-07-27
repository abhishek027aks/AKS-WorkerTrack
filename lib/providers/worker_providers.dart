import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/worker_local_data_source.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/providers/dashboard_providers.dart';
import 'package:aks_workertrack/repositories/worker_repository.dart';
import 'package:aks_workertrack/services/worker_photo_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<WorkerRepository> workerRepositoryProvider = Provider<WorkerRepository>((Ref ref) => WorkerRepository(WorkerLocalDataSource(AppDatabase.instance), WorkerPhotoService()));
final workersProvider = FutureProvider.family<List<Worker>, WorkerFilter>((Ref ref, WorkerFilter filter) => ref.watch(workerRepositoryProvider).getWorkers(filter));
final workerProvider = FutureProvider.family<Worker?, int>((Ref ref, int id) => ref.watch(workerRepositoryProvider).getWorker(id));

class WorkerActions {
  WorkerActions(this.ref);
  final Ref ref;
  WorkerRepository get _repository => ref.read(workerRepositoryProvider);

  Future<Worker> add(WorkerInput input) async { final worker = await _repository.addWorker(input); _refresh(); return worker; }
  Future<Worker> update(Worker worker, WorkerInput input) async { final result = await _repository.updateWorker(worker, input); _refresh(worker.id); return result; }
  Future<void> archive(int id) async { await _repository.archiveWorker(id); _refresh(id); }
  Future<void> restore(int id) async { await _repository.restoreWorker(id); _refresh(id); }
  Future<void> delete(Worker worker) async { await _repository.deleteWorker(worker); _refresh(worker.id); }
  Future<String?> selectPhoto() => _repository.selectPhoto();

  void _refresh([int? id]) { ref.invalidate(dashboardMetricsProvider); ref.invalidate(workersProvider); if (id != null) ref.invalidate(workerProvider(id)); }
}

final Provider<WorkerActions> workerActionsProvider = Provider<WorkerActions>((Ref ref) => WorkerActions(ref));

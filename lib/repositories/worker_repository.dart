import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/worker_local_data_source.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/services/worker_photo_service.dart';

// =============================================================================
// PROVIDERS
// =============================================================================

/// Provider for the main SQLite / Drift database instance.
/// Using Singleton getter `.instance` since the constructor is private.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance; 
});

/// Provider for local database data source with injected database instance.
final workerLocalDataSourceProvider = Provider<WorkerLocalDataSource>((ref) {
  final appDatabase = ref.watch(appDatabaseProvider);
  return WorkerLocalDataSource(appDatabase);
});

/// Provider for managing worker photos.
final workerPhotoServiceProvider = Provider<WorkerPhotoService>((ref) {
  return WorkerPhotoService();
});

/// Global Provider for [WorkerRepository].
final workerRepositoryProvider = Provider<WorkerRepository>((ref) {
  final dataSource = ref.watch(workerLocalDataSourceProvider);
  final photoService = ref.watch(workerPhotoServiceProvider);
  return WorkerRepository(dataSource, photoService);
});

// =============================================================================
// REPOSITORY CLASS
// =============================================================================

/// Repository responsible for coordinating worker data operations between 
/// the local database source and photo storage services.
class WorkerRepository {
  WorkerRepository(this._source, this._photoService);

  final WorkerLocalDataSource _source;
  final WorkerPhotoService _photoService;

  // ---------------------------------------------------------------------------
  // Read Operations
  // ---------------------------------------------------------------------------

  /// Fetches a list of workers matching the provided [filter].
  Future<List<Worker>> getWorkers(WorkerFilter filter) =>
      _source.getWorkers(filter);

  /// Returns the total count of workers matching the optional [filter].
  Future<int> countWorkers({WorkerFilter? filter}) =>
      _source.countWorkers(filter: filter);

  /// Fetches a single worker by their unique database [id].
  Future<Worker?> getWorkerById(int id) => _source.getWorkerById(id);

  /// Direct alias/wrapper for [getWorkerById] to fix legacy method calls.
  Future<Worker?> getWorker(int id) => getWorkerById(id);

  /// Fetches a single worker by their unique [code].
  Future<Worker?> getWorkerByCode(String code) => _source.getWorkerByCode(code);

  // ---------------------------------------------------------------------------
  // Single Worker Mutations
  // ---------------------------------------------------------------------------

  /// Creates and stores a new worker entry.
  Future<Worker> addWorker(WorkerInput input) => _source.addWorker(input);

  /// Updates an existing [worker]'s details. Clean up old photo if path changed.
  Future<Worker> updateWorker(Worker worker, WorkerInput input) async {
    final result = await _source.updateWorker(worker.id, input);
    
    // Cleanup old photo if new photo was uploaded/changed
    if (worker.photoPath != result.photoPath && worker.photoPath != null) {
      await _photoService.deleteIfStored(worker.photoPath!);
    }
    return result;
  }

  /// Soft-deletes / archives a worker by [id].
  Future<void> archiveWorker(int id) => _source.archiveWorker(id);

  /// Restores an archived worker by [id].
  Future<void> restoreWorker(int id) => _source.restoreWorker(id);

  /// Permanently deletes a [worker] from the database and removes their stored photo.
  Future<void> deleteWorker(Worker worker) async {
    await _source.hardDeleteWorker(worker.id);
    if (worker.photoPath != null) {
      await _photoService.deleteIfStored(worker.photoPath!);
    }
  }

  // ---------------------------------------------------------------------------
  // Batch Operations
  // ---------------------------------------------------------------------------

  /// Inserts multiple workers in a single operation and returns their generated IDs.
  Future<List<int>> insertWorkers(List<WorkerInput> inputs) =>
      _source.insertWorkers(inputs);

  /// Updates multiple workers given a map of worker IDs to their updated inputs.
  Future<void> updateWorkers(Map<int, WorkerInput> inputs) =>
      _source.updateWorkers(inputs);

  /// Archives multiple workers by their [ids].
  Future<void> archiveWorkers(List<int> ids) => _source.archiveWorkers(ids);

  /// Restores multiple archived workers by their [ids].
  Future<void> restoreWorkers(List<int> ids) => _source.restoreWorkers(ids);

  // ---------------------------------------------------------------------------
  // Helper / Photo Services
  // ---------------------------------------------------------------------------

  /// Launches photo picker and returns the stored image path.
  Future<String?> selectPhoto() => _photoService.selectAndStorePhoto();
}
import 'package:aks_workertrack/database/worker_local_data_source.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/services/worker_photo_service.dart';

class WorkerRepository {
  WorkerRepository(this._source, this._photoService);
  final WorkerLocalDataSource _source;
  final WorkerPhotoService _photoService;

  Future<List<Worker>> getWorkers(WorkerFilter filter) => _source.getWorkers(filter);
  Future<Worker?> getWorker(int id) => _source.getWorker(id);
  Future<Worker> addWorker(WorkerInput input) => _source.addWorker(input);

  Future<Worker> updateWorker(Worker worker, WorkerInput input) async {
    final result = await _source.updateWorker(worker.id, input);
    if (worker.photoPath != result.photoPath) await _photoService.deleteIfStored(worker.photoPath);
    return result;
  }

  Future<void> archiveWorker(int id) => _source.setArchived(id, true);
  Future<void> restoreWorker(int id) => _source.setArchived(id, false);

  Future<void> deleteWorker(Worker worker) async {
    await _source.deleteWorker(worker.id);
    await _photoService.deleteIfStored(worker.photoPath);
  }

  Future<String?> selectPhoto() => _photoService.selectAndStorePhoto();
}

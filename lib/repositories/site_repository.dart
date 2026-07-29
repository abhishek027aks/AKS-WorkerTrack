import 'package:aks_workertrack/database/site_local_data_source.dart';
import 'package:aks_workertrack/models/site.dart';
import 'package:aks_workertrack/models/worker.dart';

class SiteRepository {
  SiteRepository(this._source);
  final SiteLocalDataSource _source;

  Future<List<SiteWithWorkerCount>> getSites() => _source.getSites();

  Future<int> addSite(SiteInput input) => _source.addSite(input);

  Future<void> updateSite(int id, SiteInput input) => _source.updateSite(id, input);

  Future<void> deleteSite(int id) => _source.deleteSite(id);

  Future<List<Worker>> getAssignedWorkers(int siteId) => _source.getAssignedWorkers(siteId);

  Future<void> assignWorker(int siteId, int workerId) => _source.assignWorker(siteId, workerId);

  Future<void> unassignWorker(int siteId, int workerId) => _source.unassignWorker(siteId, workerId);
}

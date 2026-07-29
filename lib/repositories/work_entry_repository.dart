import 'package:aks_workertrack/database/work_entry_local_data_source.dart';
import 'package:aks_workertrack/models/work_entry.dart';

class WorkEntryRepository {
  WorkEntryRepository(this._source);
  final WorkEntryLocalDataSource _source;

  Future<List<WorkEntryWithNames>> getEntries({int? workerId, int? siteId, DateTime? from, DateTime? to}) =>
      _source.getEntries(workerId: workerId, siteId: siteId, from: from, to: to);

  Future<int> addEntry(WorkEntryInput input) => _source.addEntry(input);

  Future<void> updateEntry(int id, WorkEntryInput input) => _source.updateEntry(id, input);

  Future<void> deleteEntry(int id) => _source.deleteEntry(id);
}

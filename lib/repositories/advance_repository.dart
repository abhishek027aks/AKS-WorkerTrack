import 'package:aks_workertrack/database/advance_local_data_source.dart';
import 'package:aks_workertrack/models/advance.dart';

class AdvanceRepository {
  AdvanceRepository(this._source);
  final AdvanceLocalDataSource _source;

  Future<List<AdvanceWithWorker>> getAdvances({int? workerId}) => _source.getAdvances(workerId: workerId);

  Future<int> addAdvance(AdvanceInput input) => _source.addAdvance(input);

  Future<void> updateAdvance(int id, AdvanceInput input) => _source.updateAdvance(id, input);

  Future<void> deleteAdvance(int id) => _source.deleteAdvance(id);

  Future<double> getTotalAdvances(int workerId) => _source.getTotalAdvances(workerId);
}

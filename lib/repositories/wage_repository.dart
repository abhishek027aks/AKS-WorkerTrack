import 'package:aks_workertrack/database/wage_local_data_source.dart';
import 'package:aks_workertrack/models/wage.dart';

class WageRepository {
  WageRepository(this._source);
  final WageLocalDataSource _source;

  Future<List<WorkerWageSummary>> getWageSummary({required DateTime from, required DateTime to}) =>
      _source.getWageSummary(from: from, to: to);

  Future<double> getWorkerEarnedTotal(int workerId, {DateTime? from, DateTime? to}) =>
      _source.getWorkerEarnedTotal(workerId, from: from, to: to);
}

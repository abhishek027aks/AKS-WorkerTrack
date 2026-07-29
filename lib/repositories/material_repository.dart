import 'package:aks_workertrack/database/material_local_data_source.dart';
import 'package:aks_workertrack/models/material_issue.dart';

class MaterialRepository {
  MaterialRepository(this._source);
  final MaterialLocalDataSource _source;

  Future<List<MaterialIssueWithNames>> getIssues({int? siteId}) => _source.getIssues(siteId: siteId);

  Future<int> addIssue(MaterialIssueInput input) => _source.addIssue(input);

  Future<void> updateIssue(int id, MaterialIssueInput input) => _source.updateIssue(id, input);

  Future<void> deleteIssue(int id) => _source.deleteIssue(id);

  Future<void> markReturned(int id, DateTime returnDate) => _source.markReturned(id, returnDate);
}

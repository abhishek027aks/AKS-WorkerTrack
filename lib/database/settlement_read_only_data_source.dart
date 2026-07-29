import 'package:aks_workertrack/database/app_database.dart';

/// Placeholder data source — only exposes what the financial summary needs
/// today. When the full Salary Settlement feature (#9 in the spec) is built,
/// this should grow into a proper SettlementLocalDataSource with CRUD,
/// mirroring AdvanceLocalDataSource.
class SettlementReadOnlyDataSource {
  SettlementReadOnlyDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  /// Sum of every settlement payment ever made to a worker.
  Future<double> getTotalSettled(int workerId) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_paid), 0) AS total FROM settlements WHERE worker_id = ?',
      <Object?>[workerId],
    );
    return (result.first['total'] as num).toDouble();
  }
}

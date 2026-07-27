import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/dashboard_metrics.dart';
import 'package:intl/intl.dart';

class DashboardRepository {
  DashboardRepository(this._database);
  final AppDatabase _database;

  Future<DashboardMetrics> loadMetrics({DateTime? date}) async {
    final String day = DateFormat('yyyy-MM-dd').format(date ?? DateTime.now());
    final db = await _database.database;
    final List<Map<String, Object?>> result = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM workers WHERE status = 'active') AS total_workers,
        (SELECT COUNT(*) FROM attendance WHERE attendance_date = ? AND status = 'present') AS present_today,
        (SELECT COUNT(*) FROM attendance WHERE attendance_date = ? AND status = 'absent') AS absent_today,
        (SELECT COUNT(*) FROM attendance WHERE attendance_date = ? AND status = 'half_day') AS half_day_today,
        (SELECT COUNT(*) FROM attendance WHERE attendance_date = ? AND status = 'leave') AS leave_today,
        (SELECT COUNT(*) FROM sites WHERE status = 'active') AS active_sites,
        (SELECT COALESCE(SUM(amount), 0) FROM advances) AS total_advance,
        (SELECT COALESCE(SUM(work_value), 0) FROM work_entries) AS total_work_value,
        (SELECT COUNT(*) FROM workers w WHERE w.status = 'active' AND
          (COALESCE((SELECT SUM(work_value) FROM work_entries e WHERE e.worker_id = w.id), 0) -
           COALESCE((SELECT SUM(amount) FROM advances a WHERE a.worker_id = w.id), 0) -
           COALESCE((SELECT SUM(amount_paid) FROM settlements s WHERE s.worker_id = w.id), 0)) != 0) AS pending_settlements,
        (SELECT COUNT(*) FROM material_issues WHERE status = 'issued') AS materials_issued,
        (SELECT COALESCE(SUM(work_value), 0) FROM work_entries WHERE entry_date = ?) AS today_work_value
    ''', <Object?>[day, day, day, day, day]);
    final row = result.single;
    final double advance = _number(row['total_advance']);
    final double workValue = _number(row['total_work_value']);
    return DashboardMetrics(
      totalWorkers: _integer(row['total_workers']),
      presentToday: _integer(row['present_today']),
      absentToday: _integer(row['absent_today']),
      halfDayToday: _integer(row['half_day_today']),
      leaveToday: _integer(row['leave_today']),
      activeSites: _integer(row['active_sites']),
      totalAdvance: advance,
      totalWorkValue: workValue,
      outstandingBalance: workValue - advance,
      pendingSettlements: _integer(row['pending_settlements']),
      materialsIssued: _integer(row['materials_issued']),
      todayWorkValue: _number(row['today_work_value']),
    );
  }

  int _integer(Object? value) => (value as num?)?.toInt() ?? 0;
  double _number(Object? value) => (value as num?)?.toDouble() ?? 0;
}

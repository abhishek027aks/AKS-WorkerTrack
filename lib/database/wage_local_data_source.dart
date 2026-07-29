import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/wage.dart';
import 'package:intl/intl.dart';

class WageLocalDataSource {
  WageLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  static String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// One row per active worker, with attendance counts and computed wage for
  /// the inclusive [from, to] range.
  Future<List<WorkerWageSummary>> getWageSummary({required DateTime from, required DateTime to}) async {
    final db = await _appDatabase.database;

    final rows = await db.rawQuery('''
      SELECT
        w.id AS worker_id,
        w.worker_code,
        w.name AS worker_name,
        w.daily_wage,
        SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END) AS present_days,
        SUM(CASE WHEN a.status = 'half_day' THEN 1 ELSE 0 END) AS half_days,
        SUM(CASE WHEN a.status = 'absent' THEN 1 ELSE 0 END) AS absent_days,
        SUM(CASE WHEN a.status = 'leave' THEN 1 ELSE 0 END) AS leave_days
      FROM workers w
      LEFT JOIN attendance a
        ON a.worker_id = w.id AND a.attendance_date BETWEEN ? AND ?
      WHERE w.status = 'active'
      GROUP BY w.id
      ORDER BY w.name COLLATE NOCASE
    ''', <Object?>[_formatDate(from), _formatDate(to)]);

    return rows
        .map((row) => WorkerWageSummary(
              workerId: row['worker_id'] as int,
              workerCode: row['worker_code'] as String,
              workerName: row['worker_name'] as String,
              dailyWage: (row['daily_wage'] as num).toDouble(),
              presentDays: (row['present_days'] as num?)?.toInt() ?? 0,
              halfDays: (row['half_days'] as num?)?.toInt() ?? 0,
              absentDays: (row['absent_days'] as num?)?.toInt() ?? 0,
              leaveDays: (row['leave_days'] as num?)?.toInt() ?? 0,
            ))
        .toList();
  }

  /// All-time (or bounded) earned wage total for a single worker — used by
  /// the worker financial summary. Includes workers regardless of status so
  /// history still shows correctly if a worker is later archived.
  Future<double> getWorkerEarnedTotal(int workerId, {DateTime? from, DateTime? to}) async {
    final db = await _appDatabase.database;

    final List<String> where = <String>['w.id = ?'];
    final List<Object?> args = <Object?>[workerId];
    if (from != null) {
      where.add('a.attendance_date >= ?');
      args.add(_formatDate(from));
    }
    if (to != null) {
      where.add('a.attendance_date <= ?');
      args.add(_formatDate(to));
    }

    final result = await db.rawQuery('''
      SELECT
        w.daily_wage,
        SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END) AS present_days,
        SUM(CASE WHEN a.status = 'half_day' THEN 1 ELSE 0 END) AS half_days
      FROM workers w
      LEFT JOIN attendance a ON a.worker_id = w.id
      WHERE ${where.join(' AND ')}
      GROUP BY w.id
    ''', args);

    if (result.isEmpty) return 0;

    final double dailyWage = (result.first['daily_wage'] as num).toDouble();
    final int presentDays = (result.first['present_days'] as num?)?.toInt() ?? 0;
    final int halfDays = (result.first['half_days'] as num?)?.toInt() ?? 0;
    return (presentDays + (halfDays * 0.5)) * dailyWage;
  }
}

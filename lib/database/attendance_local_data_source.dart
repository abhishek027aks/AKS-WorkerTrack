import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/attendance.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

class AttendanceLocalDataSource {
  AttendanceLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  static String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// Returns every active worker joined against their attendance row (if any)
  /// for [date] — workers with no row yet come back with `status: null`.
  Future<List<WorkerAttendanceEntry>> getDailyAttendance(DateTime date) async {
    final db = await _appDatabase.database;
    final String day = _formatDate(date);

    final rows = await db.rawQuery('''
      SELECT
        w.id AS worker_id,
        w.worker_code,
        w.name AS worker_name,
        a.status AS att_status,
        a.notes AS att_notes
      FROM workers w
      LEFT JOIN attendance a
        ON a.worker_id = w.id AND a.attendance_date = ?
      WHERE w.status = 'active'
      ORDER BY w.name COLLATE NOCASE
    ''', <Object?>[day]);

    return rows
        .map((row) => WorkerAttendanceEntry(
              workerId: row['worker_id'] as int,
              workerCode: row['worker_code'] as String,
              workerName: row['worker_name'] as String,
              status: AttendanceStatus.fromString(row['att_status'] as String?),
              notes: row['att_notes'] as String?,
            ))
        .toList();
  }

  /// Saves the whole day's marking in one transaction. Entries mapped to
  /// `null` status have their attendance row (if any) removed — i.e. marked
  /// back to "unmarked" rather than stored as some sentinel value.
  Future<void> saveDailyAttendance(DateTime date, Map<int, AttendanceStatus?> entries) async {
    final db = await _appDatabase.database;
    final String day = _formatDate(date);

    await db.transaction((txn) async {
      final batch = txn.batch();

      for (final entry in entries.entries) {
        final int workerId = entry.key;
        final AttendanceStatus? status = entry.value;

        if (status == null) {
          batch.delete(
            AttendanceTable.table,
            where: '${AttendanceTable.workerId} = ? AND ${AttendanceTable.attendanceDate} = ?',
            whereArgs: <Object?>[workerId, day],
          );
        } else {
          batch.insert(
            AttendanceTable.table,
            <String, Object?>{
              AttendanceTable.workerId: workerId,
              AttendanceTable.attendanceDate: day,
              AttendanceTable.status: status.value,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await batch.commit(noResult: true);
    });
  }

  /// Attendance history for a single worker, most recent first.
  Future<List<Attendance>> getWorkerHistory(int workerId, {DateTime? from, DateTime? to}) async {
    final db = await _appDatabase.database;

    final List<String> where = <String>['${AttendanceTable.workerId} = ?'];
    final List<Object?> args = <Object?>[workerId];

    if (from != null) {
      where.add('${AttendanceTable.attendanceDate} >= ?');
      args.add(_formatDate(from));
    }
    if (to != null) {
      where.add('${AttendanceTable.attendanceDate} <= ?');
      args.add(_formatDate(to));
    }

    final rows = await db.query(
      AttendanceTable.table,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: '${AttendanceTable.attendanceDate} DESC',
    );

    return rows.map(Attendance.fromMap).toList();
  }

  /// Simple present/absent/half-day/leave counts for a worker within a range —
  /// used for the monthly summary chip on the history view.
  Future<Map<AttendanceStatus, int>> getWorkerSummary(int workerId, {required DateTime from, required DateTime to}) async {
    final history = await getWorkerHistory(workerId, from: from, to: to);
    final Map<AttendanceStatus, int> counts = {for (final s in AttendanceStatus.values) s: 0};
    for (final record in history) {
      counts[record.status] = (counts[record.status] ?? 0) + 1;
    }
    return counts;
  }
}

import 'package:aks_workertrack/database/attendance_local_data_source.dart';
import 'package:aks_workertrack/models/attendance.dart';

class AttendanceRepository {
  AttendanceRepository(this._source);
  final AttendanceLocalDataSource _source;

  Future<List<WorkerAttendanceEntry>> getDailyAttendance(DateTime date) =>
      _source.getDailyAttendance(date);

  Future<void> saveDailyAttendance(DateTime date, Map<int, AttendanceStatus?> entries) =>
      _source.saveDailyAttendance(date, entries);

  Future<List<Attendance>> getWorkerHistory(int workerId, {DateTime? from, DateTime? to}) =>
      _source.getWorkerHistory(workerId, from: from, to: to);

  Future<Map<AttendanceStatus, int>> getWorkerSummary(int workerId, {required DateTime from, required DateTime to}) =>
      _source.getWorkerSummary(workerId, from: from, to: to);
}

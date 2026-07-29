import 'package:flutter/foundation.dart';

// ==========================================
// DATABASE CONSTANTS
// ==========================================

class AttendanceTable {
  const AttendanceTable._();

  static const table = 'attendance';

  static const id = 'id';
  static const workerId = 'worker_id';
  static const attendanceDate = 'attendance_date';
  static const status = 'status';
  static const notes = 'notes';
}

// ==========================================
// ENUM
// ==========================================

enum AttendanceStatus {
  present,
  absent,
  halfDay,
  leave;

  /// DB-stored value — matches the strings used in dashboard_repository.dart's queries.
  String get value => switch (this) {
        AttendanceStatus.present => 'present',
        AttendanceStatus.absent => 'absent',
        AttendanceStatus.halfDay => 'half_day',
        AttendanceStatus.leave => 'leave',
      };

  static AttendanceStatus? fromString(String? value) {
    switch (value) {
      case 'present':
        return AttendanceStatus.present;
      case 'absent':
        return AttendanceStatus.absent;
      case 'half_day':
        return AttendanceStatus.halfDay;
      case 'leave':
        return AttendanceStatus.leave;
      default:
        return null;
    }
  }
}

extension AttendanceStatusX on AttendanceStatus {
  String get label => switch (this) {
        AttendanceStatus.present => 'Present',
        AttendanceStatus.absent => 'Absent',
        AttendanceStatus.halfDay => 'Half Day',
        AttendanceStatus.leave => 'Leave',
      };
}

// ==========================================
// MODELS
// ==========================================

/// A single saved attendance record.
@immutable
class Attendance {
  const Attendance({
    required this.id,
    required this.workerId,
    required this.date,
    required this.status,
    this.notes,
  });

  final int id;
  final int workerId;
  final DateTime date;
  final AttendanceStatus status;
  final String? notes;

  factory Attendance.fromMap(Map<String, Object?> map) => Attendance(
        id: map[AttendanceTable.id] as int,
        workerId: map[AttendanceTable.workerId] as int,
        date: DateTime.parse(map[AttendanceTable.attendanceDate] as String),
        status: AttendanceStatus.fromString(map[AttendanceTable.status] as String?) ?? AttendanceStatus.present,
        notes: map[AttendanceTable.notes] as String?,
      );
}

/// One row in the daily marking grid: a worker plus their (possibly unmarked)
/// attendance status for the selected date. Not a raw DB row — this is a
/// joined/derived view built by [AttendanceLocalDataSource.getDailyAttendance].
@immutable
class WorkerAttendanceEntry {
  const WorkerAttendanceEntry({
    required this.workerId,
    required this.workerCode,
    required this.workerName,
    this.status,
    this.notes,
  });

  final int workerId;
  final String workerCode;
  final String workerName;
  final AttendanceStatus? status;
  final String? notes;

  bool get isMarked => status != null;

  WorkerAttendanceEntry copyWith({AttendanceStatus? status, bool clearStatus = false, String? notes}) {
    return WorkerAttendanceEntry(
      workerId: workerId,
      workerCode: workerCode,
      workerName: workerName,
      status: clearStatus ? null : (status ?? this.status),
      notes: notes ?? this.notes,
    );
  }
}

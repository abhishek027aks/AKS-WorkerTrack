import 'package:flutter/foundation.dart';

@immutable
class WorkerWageSummary {
  const WorkerWageSummary({
    required this.workerId,
    required this.workerCode,
    required this.workerName,
    required this.dailyWage,
    required this.presentDays,
    required this.halfDays,
    required this.absentDays,
    required this.leaveDays,
  });

  final int workerId;
  final String workerCode;
  final String workerName;
  final double dailyWage;
  final int presentDays;
  final int halfDays;
  final int absentDays;
  final int leaveDays;

  /// Present days count fully; half days count at 0.5x; absent/leave earn nothing.
  double get totalWage => (presentDays + (halfDays * 0.5)) * dailyWage;

  int get markedDays => presentDays + halfDays + absentDays + leaveDays;
}

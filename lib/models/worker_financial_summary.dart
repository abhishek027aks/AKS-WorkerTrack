import 'package:flutter/foundation.dart';

@immutable
class WorkerFinancialSummary {
  const WorkerFinancialSummary({
    required this.totalEarned,
    required this.totalAdvances,
    required this.totalSettled,
  });

  /// All-time wage earned, computed from attendance x daily wage.
  final double totalEarned;

  /// All-time advances given to the worker.
  final double totalAdvances;

  /// All-time settlement payments made to the worker.
  final double totalSettled;

  /// "Total Paid / Advance" in the spec — everything already handed over.
  double get totalPaid => totalAdvances + totalSettled;

  /// What the contractor still owes this worker.
  double get remainingBalance => totalEarned - totalPaid;
}

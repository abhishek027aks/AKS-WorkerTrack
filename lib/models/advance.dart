import 'package:flutter/foundation.dart';

class AdvanceTable {
  const AdvanceTable._();

  static const table = 'advances';

  static const id = 'id';
  static const workerId = 'worker_id';
  static const advanceDate = 'advance_date';
  static const amount = 'amount';
  static const reason = 'reason';
  static const notes = 'notes';
  static const createdAt = 'created_at';
}

@immutable
class Advance {
  const Advance({
    required this.id,
    required this.workerId,
    required this.date,
    required this.amount,
    this.reason,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final int workerId;
  final DateTime date;
  final double amount;
  final String? reason;
  final String? notes;
  final DateTime createdAt;

  factory Advance.fromMap(Map<String, Object?> map) => Advance(
        id: map[AdvanceTable.id] as int,
        workerId: map[AdvanceTable.workerId] as int,
        date: DateTime.parse(map[AdvanceTable.advanceDate] as String),
        amount: (map[AdvanceTable.amount] as num).toDouble(),
        reason: map[AdvanceTable.reason] as String?,
        notes: map[AdvanceTable.notes] as String?,
        createdAt: DateTime.parse(map[AdvanceTable.createdAt] as String),
      );
}

/// An [Advance] joined with the worker's name/code, for the ledger list view.
@immutable
class AdvanceWithWorker {
  const AdvanceWithWorker({
    required this.advance,
    required this.workerName,
    required this.workerCode,
  });

  final Advance advance;
  final String workerName;
  final String workerCode;

  int get id => advance.id;
  int get workerId => advance.workerId;
  DateTime get date => advance.date;
  double get amount => advance.amount;
  String? get reason => advance.reason;
  String? get notes => advance.notes;
}

@immutable
class AdvanceInput {
  const AdvanceInput({
    required this.workerId,
    required this.date,
    required this.amount,
    this.reason,
    this.notes,
  });

  final int workerId;
  final DateTime date;
  final double amount;
  final String? reason;
  final String? notes;
}

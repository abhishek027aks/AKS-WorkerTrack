import 'package:flutter/foundation.dart';

class WorkEntryTable {
  const WorkEntryTable._();

  static const table = 'work_entries';

  static const id = 'id';
  static const workerId = 'worker_id';
  static const siteId = 'site_id';
  static const entryDate = 'entry_date';
  static const description = 'description';
  static const quantity = 'quantity';
  static const workValue = 'work_value';
  static const notes = 'notes';
  static const createdAt = 'created_at';
}

@immutable
class WorkEntry {
  const WorkEntry({
    required this.id,
    required this.workerId,
    this.siteId,
    required this.date,
    required this.description,
    this.quantity,
    required this.workValue,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final int workerId;
  final int? siteId;
  final DateTime date;
  final String description;
  final double? quantity;
  final double workValue;
  final String? notes;
  final DateTime createdAt;

  factory WorkEntry.fromMap(Map<String, Object?> map) => WorkEntry(
        id: map[WorkEntryTable.id] as int,
        workerId: map[WorkEntryTable.workerId] as int,
        siteId: map[WorkEntryTable.siteId] as int?,
        date: DateTime.parse(map[WorkEntryTable.entryDate] as String),
        description: map[WorkEntryTable.description] as String,
        quantity: (map[WorkEntryTable.quantity] as num?)?.toDouble(),
        workValue: (map[WorkEntryTable.workValue] as num).toDouble(),
        notes: map[WorkEntryTable.notes] as String?,
        createdAt: DateTime.parse(map[WorkEntryTable.createdAt] as String),
      );
}

/// A [WorkEntry] joined with worker/site names for the list view.
@immutable
class WorkEntryWithNames {
  const WorkEntryWithNames({
    required this.entry,
    required this.workerName,
    required this.workerCode,
    this.siteName,
  });

  final WorkEntry entry;
  final String workerName;
  final String workerCode;
  final String? siteName;

  int get id => entry.id;
  int get workerId => entry.workerId;
  int? get siteId => entry.siteId;
  DateTime get date => entry.date;
  String get description => entry.description;
  double? get quantity => entry.quantity;
  double get workValue => entry.workValue;
  String? get notes => entry.notes;
}

@immutable
class WorkEntryInput {
  const WorkEntryInput({
    required this.workerId,
    this.siteId,
    required this.date,
    required this.description,
    this.quantity,
    required this.workValue,
    this.notes,
  });

  final int workerId;
  final int? siteId;
  final DateTime date;
  final String description;
  final double? quantity;
  final double workValue;
  final String? notes;
}

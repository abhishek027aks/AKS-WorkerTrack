import 'package:flutter/foundation.dart';

class MaterialTable {
  const MaterialTable._();

  static const table = 'material_issues';

  static const id = 'id';
  static const workerId = 'worker_id';
  static const siteId = 'site_id';
  static const materialName = 'material_name';
  static const quantity = 'quantity';
  static const issueDate = 'issue_date';
  static const returnDate = 'return_date';
  static const status = 'status';
  static const notes = 'notes';
  static const createdAt = 'created_at';
}

enum MaterialStatus {
  issued,
  returned;

  String get value => this == MaterialStatus.returned ? 'returned' : 'issued';
  String get label => this == MaterialStatus.returned ? 'Returned' : 'Issued';

  static MaterialStatus fromString(String? value) => value == 'returned' ? MaterialStatus.returned : MaterialStatus.issued;
}

@immutable
class MaterialIssue {
  const MaterialIssue({
    required this.id,
    this.workerId,
    this.siteId,
    required this.materialName,
    required this.quantity,
    required this.issueDate,
    this.returnDate,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final int? workerId;
  final int? siteId;
  final String materialName;
  final double quantity;
  final DateTime issueDate;
  final DateTime? returnDate;
  final MaterialStatus status;
  final String? notes;
  final DateTime createdAt;

  factory MaterialIssue.fromMap(Map<String, Object?> map) => MaterialIssue(
        id: map[MaterialTable.id] as int,
        workerId: map[MaterialTable.workerId] as int?,
        siteId: map[MaterialTable.siteId] as int?,
        materialName: map[MaterialTable.materialName] as String,
        quantity: (map[MaterialTable.quantity] as num).toDouble(),
        issueDate: DateTime.parse(map[MaterialTable.issueDate] as String),
        returnDate: (map[MaterialTable.returnDate] as String?) != null ? DateTime.parse(map[MaterialTable.returnDate] as String) : null,
        status: MaterialStatus.fromString(map[MaterialTable.status] as String?),
        notes: map[MaterialTable.notes] as String?,
        createdAt: DateTime.parse(map[MaterialTable.createdAt] as String),
      );
}

/// A [MaterialIssue] joined with worker/site names for the list view.
@immutable
class MaterialIssueWithNames {
  const MaterialIssueWithNames({
    required this.issue,
    this.workerName,
    this.siteName,
  });

  final MaterialIssue issue;
  final String? workerName;
  final String? siteName;

  int get id => issue.id;
  int? get workerId => issue.workerId;
  int? get siteId => issue.siteId;
  String get materialName => issue.materialName;
  double get quantity => issue.quantity;
  DateTime get issueDate => issue.issueDate;
  DateTime? get returnDate => issue.returnDate;
  MaterialStatus get status => issue.status;
  String? get notes => issue.notes;
}

@immutable
class MaterialIssueInput {
  const MaterialIssueInput({
    this.workerId,
    this.siteId,
    required this.materialName,
    required this.quantity,
    required this.issueDate,
    this.returnDate,
    required this.status,
    this.notes,
  });

  final int? workerId;
  final int? siteId;
  final String materialName;
  final double quantity;
  final DateTime issueDate;
  final DateTime? returnDate;
  final MaterialStatus status;
  final String? notes;
}

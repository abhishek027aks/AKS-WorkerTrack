import 'package:flutter/foundation.dart';

class SiteTable {
  const SiteTable._();

  static const table = 'sites';

  static const id = 'id';
  static const name = 'name';
  static const clientName = 'client_name';
  static const address = 'address';
  static const status = 'status';
  static const startDate = 'start_date';
  static const endDate = 'end_date';
  static const description = 'description';
  static const createdAt = 'created_at';
}

enum SiteStatus {
  active,
  completed,
  onHold;

  String get value => switch (this) {
        SiteStatus.active => 'active',
        SiteStatus.completed => 'completed',
        SiteStatus.onHold => 'on_hold',
      };

  String get label => switch (this) {
        SiteStatus.active => 'Active',
        SiteStatus.completed => 'Completed',
        SiteStatus.onHold => 'On Hold',
      };

  static SiteStatus fromString(String? value) {
    switch (value) {
      case 'completed':
        return SiteStatus.completed;
      case 'on_hold':
        return SiteStatus.onHold;
      case 'active':
      default:
        return SiteStatus.active;
    }
  }
}

@immutable
class Site {
  const Site({
    required this.id,
    required this.name,
    required this.status,
    required this.createdAt,
    this.clientName,
    this.address,
    this.startDate,
    this.endDate,
    this.description,
  });

  final int id;
  final String name;
  final SiteStatus status;
  final DateTime createdAt;
  final String? clientName;
  final String? address;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? description;

  factory Site.fromMap(Map<String, Object?> map) => Site(
        id: map[SiteTable.id] as int,
        name: map[SiteTable.name] as String,
        clientName: map[SiteTable.clientName] as String?,
        address: map[SiteTable.address] as String?,
        status: SiteStatus.fromString(map[SiteTable.status] as String?),
        startDate: (map[SiteTable.startDate] as String?) != null ? DateTime.parse(map[SiteTable.startDate] as String) : null,
        endDate: (map[SiteTable.endDate] as String?) != null ? DateTime.parse(map[SiteTable.endDate] as String) : null,
        description: map[SiteTable.description] as String?,
        createdAt: DateTime.parse(map[SiteTable.createdAt] as String),
      );
}

/// A [Site] with its assigned worker count — for the list view, so we don't
/// need a separate query per card.
@immutable
class SiteWithWorkerCount {
  const SiteWithWorkerCount({required this.site, required this.workerCount});
  final Site site;
  final int workerCount;
}

@immutable
class SiteInput {
  const SiteInput({
    required this.name,
    required this.status,
    this.clientName,
    this.address,
    this.startDate,
    this.endDate,
    this.description,
  });

  final String name;
  final SiteStatus status;
  final String? clientName;
  final String? address;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? description;
}

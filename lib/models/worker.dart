import 'package:flutter/foundation.dart';

// ==========================================
// TYPEDEFS
// ==========================================

/// Strong type definition for Worker ID to prevent primitive type mixing.
typedef WorkerId = int;

// ==========================================
// DATABASE CONSTANTS
// ==========================================

/// Centralized database column and table names.
class WorkerTable {
  const WorkerTable._();

  static const table = 'workers';

  static const id = 'id';
  static const workerCode = 'worker_code';
  static const name = 'name';
  static const gender = 'gender';
  static const mobile = 'mobile';
  static const address = 'address';
  static const aadhaar = 'aadhaar';
  static const emergencyContact = 'emergency_contact';
  static const bloodGroup = 'blood_group';
  static const photoPath = 'photo_path';
  static const joinedOn = 'joined_on';
  static const dailyWage = 'daily_wage';
  static const overtimeRate = 'overtime_rate';
  static const status = 'status';
  static const notes = 'notes';
  static const archivedAt = 'archived_at';
  static const createdAt = 'created_at';
}

// ==========================================
// VALIDATION MESSAGES (FOR I18N/LOCALIZATION)
// ==========================================

class WorkerValidationMessage {
  const WorkerValidationMessage._();

  static const invalidName = 'Name must be at least 3 characters long.';
  static const invalidDailyWage = 'Daily wage must be greater than zero.';
  static const invalidOvertimeRate = 'Overtime rate cannot be negative.';
  static const invalidMobile = 'Please enter a valid 10-digit mobile number.';
  static const invalidAadhaar = 'Please enter a valid 12-digit identity number.';
}

// ==========================================
// ENUMS & EXTENSIONS
// ==========================================

/// Represents the status of a worker in the system.
enum WorkerStatus {
  active,
  inactive,
  archived;

  String get value => name;

  bool get isActive => this == WorkerStatus.active;
  bool get isInactive => this == WorkerStatus.inactive;
  bool get isArchived => this == WorkerStatus.archived;

  static WorkerStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'active':
        return WorkerStatus.active;
      case 'inactive':
        return WorkerStatus.inactive;
      case 'archived':
        return WorkerStatus.archived;
      default:
        return WorkerStatus.active;
    }
  }
}

extension WorkerStatusX on WorkerStatus {
  /// User-friendly label for display / UI
  String get label {
    switch (this) {
      case WorkerStatus.active:
        return 'Active';
      case WorkerStatus.inactive:
        return 'Inactive';
      case WorkerStatus.archived:
        return 'Archived';
    }
  }
}

/// Represents worker gender options.
enum Gender {
  male,
  female,
  other;

  String get value => name;

  static Gender? fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'male':
        return Gender.male;
      case 'female':
        return Gender.female;
      case 'other':
        return Gender.other;
      default:
        return null;
    }
  }
}

extension GenderX on Gender {
  /// User-friendly label for display / UI
  String get label {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
      case Gender.other:
        return 'Other';
    }
  }
}

/// Helper container for standardized blood groups.
class BloodGroups {
  const BloodGroups._();

  static const List<String> values = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];
}

/// Fields available for sorting worker lists.
enum WorkerSortBy {
  name,
  joinedDate,
  createdDate,
  dailyWage,
  status,
}

/// Sort direction.
enum SortOrder {
  ascending,
  descending,
}

// ==========================================
// VALIDATOR
// ==========================================

/// Validation logic for worker attributes.
class WorkerValidator {
  const WorkerValidator._();

  static bool isValidName(String value) {
    return value.trim().length >= 3;
  }

  static bool isValidMobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return true;
    }
    return RegExp(r'^[6-9]\d{9}$').hasMatch(value.trim());
  }

  static bool isValidAadhaar(String? value) {
    if (value == null || value.trim().isEmpty) {
      return true;
    }
    return RegExp(r'^\d{12}$').hasMatch(value.trim());
  }

  static bool isValidDailyWage(double wage) {
    return wage > 0;
  }

  static bool isValidOvertimeRate(double rate) {
    return rate >= 0;
  }
}

// ==========================================
// MODELS
// ==========================================

@immutable
class Worker {
  const Worker({
    required this.id,
    required this.workerCode,
    required this.name,
    required this.joinedOn,
    required this.dailyWage,
    required this.overtimeRate,
    required this.status,
    required this.createdAt,
    this.gender,
    this.mobile,
    this.address,
    this.aadhaar,
    this.emergencyContact,
    this.bloodGroup,
    this.photoPath,
    this.notes,
    this.archivedAt,
  });

  /// Factory for testing, mock initialization, and blank forms.
  factory Worker.empty() => Worker(
        id: 0,
        workerCode: '',
        name: '',
        joinedOn: DateTime.now(),
        dailyWage: 0,
        overtimeRate: 0,
        status: WorkerStatus.active,
        createdAt: DateTime.now(),
      );

  final WorkerId id;
  final String workerCode;
  final String name;
  final WorkerStatus status;
  final DateTime joinedOn;
  final DateTime createdAt;
  final Gender? gender;
  final String? mobile;
  final String? address;
  final String? aadhaar;
  final String? emergencyContact;
  final String? bloodGroup;
  final String? photoPath;
  final String? notes;
  final DateTime? archivedAt;
  final double dailyWage;
  final double overtimeRate;

  // Status & Soft Delete getters
  bool get isArchived => status == WorkerStatus.archived;
  bool get isActive => status == WorkerStatus.active;
  bool get isDeleted => archivedAt != null;

  // Avatar seed for color/avatar generators
  int get avatarSeed => id;

  // Search indexing getter
  String get searchableText {
    return [
      workerCode,
      name,
      mobile,
      aadhaar,
      address,
    ]
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join(' ')
        .toLowerCase();
  }

  // Factory constructor using WorkerTable constants and DateTime parsing
  factory Worker.fromMap(Map<String, Object?> map) => Worker(
        id: map[WorkerTable.id] as WorkerId,
        workerCode: map[WorkerTable.workerCode] as String,
        name: map[WorkerTable.name] as String,
        status: WorkerStatus.fromString(map[WorkerTable.status] as String?),
        gender: Gender.fromString(map[WorkerTable.gender] as String?),
        mobile: map[WorkerTable.mobile] as String?,
        address: map[WorkerTable.address] as String?,
        aadhaar: map[WorkerTable.aadhaar] as String?,
        emergencyContact: map[WorkerTable.emergencyContact] as String?,
        bloodGroup: map[WorkerTable.bloodGroup] as String?,
        photoPath: map[WorkerTable.photoPath] as String?,
        joinedOn: DateTime.parse(map[WorkerTable.joinedOn] as String),
        dailyWage: (map[WorkerTable.dailyWage] as num).toDouble(),
        overtimeRate: (map[WorkerTable.overtimeRate] as num).toDouble(),
        notes: map[WorkerTable.notes] as String?,
        archivedAt: map[WorkerTable.archivedAt] != null
            ? DateTime.parse(map[WorkerTable.archivedAt] as String)
            : null,
        createdAt: DateTime.parse(map[WorkerTable.createdAt] as String),
      );

  Worker copyWith({
    WorkerId? id,
    String? workerCode,
    String? name,
    WorkerStatus? status,
    DateTime? joinedOn,
    DateTime? createdAt,
    Gender? gender,
    String? mobile,
    String? address,
    String? aadhaar,
    String? emergencyContact,
    String? bloodGroup,
    String? photoPath,
    String? notes,
    DateTime? archivedAt,
    double? dailyWage,
    double? overtimeRate,
  }) {
    return Worker(
      id: id ?? this.id,
      workerCode: workerCode ?? this.workerCode,
      name: name ?? this.name,
      status: status ?? this.status,
      joinedOn: joinedOn ?? this.joinedOn,
      createdAt: createdAt ?? this.createdAt,
      gender: gender ?? this.gender,
      mobile: mobile ?? this.mobile,
      address: address ?? this.address,
      aadhaar: aadhaar ?? this.aadhaar,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      photoPath: photoPath ?? this.photoPath,
      notes: notes ?? this.notes,
      archivedAt: archivedAt ?? this.archivedAt,
      dailyWage: dailyWage ?? this.dailyWage,
      overtimeRate: overtimeRate ?? this.overtimeRate,
    );
  }

  Map<String, Object?> toMap() {
    return {
      WorkerTable.id: id,
      WorkerTable.workerCode: workerCode,
      WorkerTable.name: name.trim(),
      WorkerTable.status: status.value,
      WorkerTable.gender: gender?.value,
      WorkerTable.mobile: mobile,
      WorkerTable.address: address,
      WorkerTable.aadhaar: aadhaar,
      WorkerTable.emergencyContact: emergencyContact,
      WorkerTable.bloodGroup: bloodGroup,
      WorkerTable.photoPath: photoPath,
      WorkerTable.joinedOn: joinedOn.toIso8601String(),
      WorkerTable.dailyWage: dailyWage,
      WorkerTable.overtimeRate: overtimeRate,
      WorkerTable.notes: notes,
      WorkerTable.archivedAt: archivedAt?.toIso8601String(),
      WorkerTable.createdAt: createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() {
    return Map<String, dynamic>.from(toMap());
  }

  factory Worker.fromJson(Map<String, dynamic> json) {
    return Worker.fromMap(json);
  }

  @override
  String toString() {
    return 'Worker(id: $id, workerCode: $workerCode, name: $name, status: ${status.value})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Worker &&
        other.id == id &&
        other.workerCode == workerCode &&
        other.name == name &&
        other.status == status &&
        other.joinedOn == joinedOn &&
        other.createdAt == createdAt &&
        other.gender == gender &&
        other.mobile == mobile &&
        other.address == address &&
        other.aadhaar == aadhaar &&
        other.emergencyContact == emergencyContact &&
        other.bloodGroup == bloodGroup &&
        other.photoPath == photoPath &&
        other.notes == notes &&
        other.archivedAt == archivedAt &&
        other.dailyWage == dailyWage &&
        other.overtimeRate == overtimeRate;
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        workerCode,
        name,
        status,
        joinedOn,
        createdAt,
        gender,
        mobile,
        address,
        aadhaar,
        emergencyContact,
        bloodGroup,
        photoPath,
        notes,
        archivedAt,
        dailyWage,
        overtimeRate,
      ]);

  String get displayName => '$workerCode • $name';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '';

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  bool get hasPhoto => photoPath != null && photoPath!.trim().isNotEmpty;
  bool get hasMobile => mobile != null && mobile!.trim().isNotEmpty;
  bool get hasAddress => address != null && address!.trim().isNotEmpty;
  bool get hasAadhaar => aadhaar != null && aadhaar!.trim().isNotEmpty;
}

@immutable
class WorkerInput {
  const WorkerInput({
    required this.name,
    required this.joinedOn,
    required this.dailyWage,
    required this.overtimeRate,
    this.gender,
    this.mobile,
    this.address,
    this.aadhaar,
    this.emergencyContact,
    this.bloodGroup,
    this.photoPath,
    this.notes,
  });

  final String name;
  final DateTime joinedOn;
  final double dailyWage;
  final double overtimeRate;
  final Gender? gender;
  final String? mobile;
  final String? address;
  final String? aadhaar;
  final String? emergencyContact;
  final String? bloodGroup;
  final String? photoPath;
  final String? notes;

  bool get isValid =>
      WorkerValidator.isValidName(name) &&
      WorkerValidator.isValidDailyWage(dailyWage) &&
      WorkerValidator.isValidOvertimeRate(overtimeRate) &&
      WorkerValidator.isValidMobile(mobile) &&
      WorkerValidator.isValidAadhaar(aadhaar);

  List<String> validateErrors() {
    final errors = <String>[];
    if (!WorkerValidator.isValidName(name)) {
      errors.add(WorkerValidationMessage.invalidName);
    }
    if (!WorkerValidator.isValidDailyWage(dailyWage)) {
      errors.add(WorkerValidationMessage.invalidDailyWage);
    }
    if (!WorkerValidator.isValidOvertimeRate(overtimeRate)) {
      errors.add(WorkerValidationMessage.invalidOvertimeRate);
    }
    if (!WorkerValidator.isValidMobile(mobile)) {
      errors.add(WorkerValidationMessage.invalidMobile);
    }
    if (!WorkerValidator.isValidAadhaar(aadhaar)) {
      errors.add(WorkerValidationMessage.invalidAadhaar);
    }
    return errors;
  }

  Worker toWorker({
    required WorkerId id,
    required String workerCode,
    required DateTime createdAt,
    WorkerStatus status = WorkerStatus.active,
  }) {
    return Worker(
      id: id,
      workerCode: workerCode,
      name: name.trim(),
      joinedOn: joinedOn,
      dailyWage: dailyWage,
      overtimeRate: overtimeRate,
      status: status,
      createdAt: createdAt,
      gender: gender,
      mobile: _clean(mobile),
      address: _clean(address),
      aadhaar: _clean(aadhaar),
      emergencyContact: _clean(emergencyContact),
      bloodGroup: _clean(bloodGroup),
      photoPath: _clean(photoPath),
      notes: _clean(notes),
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        WorkerTable.name: name.trim(),
        WorkerTable.gender: gender?.value,
        WorkerTable.mobile: _clean(mobile),
        WorkerTable.address: _clean(address),
        WorkerTable.aadhaar: _clean(aadhaar),
        WorkerTable.emergencyContact: _clean(emergencyContact),
        WorkerTable.bloodGroup: _clean(bloodGroup),
        WorkerTable.photoPath: _clean(photoPath),
        WorkerTable.joinedOn: joinedOn.toIso8601String(),
        WorkerTable.dailyWage: dailyWage,
        WorkerTable.overtimeRate: overtimeRate,
        WorkerTable.notes: _clean(notes),
      };

  static String? _clean(String? value) {
    final String trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

@immutable
class WorkerFilter {
  const WorkerFilter({
    this.query = '',
    this.statuses = const {WorkerStatus.active},
    this.sortBy = WorkerSortBy.name,
    this.sortOrder = SortOrder.ascending,
  });

  final String query;
  final Set<WorkerStatus> statuses;
  final WorkerSortBy sortBy;
  final SortOrder sortOrder;

  bool get isSearching => query.trim().isNotEmpty;

  bool get hasFilter =>
      isSearching ||
      statuses.length != 1 ||
      !statuses.contains(WorkerStatus.active);

  bool get isDefault =>
      !isSearching &&
      statuses.length == 1 &&
      statuses.contains(WorkerStatus.active) &&
      sortBy == WorkerSortBy.name &&
      sortOrder == SortOrder.ascending;

  WorkerFilter copyWith({
    String? query,
    Set<WorkerStatus>? statuses,
    WorkerSortBy? sortBy,
    SortOrder? sortOrder,
    bool? isArchived,
  }) {
    Set<WorkerStatus>? updatedStatuses = statuses;
    if (isArchived != null) {
      updatedStatuses = isArchived
          ? {WorkerStatus.archived}
          : {WorkerStatus.active, WorkerStatus.inactive};
    }

    return WorkerFilter(
      query: query ?? this.query,
      statuses: updatedStatuses ?? this.statuses,
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  WorkerFilter clear() => const WorkerFilter();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is WorkerFilter &&
        other.query == query &&
        setEquals(other.statuses, statuses) &&
        other.sortBy == sortBy &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(
        query,
        Object.hashAll(statuses),
        sortBy,
        sortOrder,
      );
}
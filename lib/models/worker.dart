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
    this.mobile,
    this.address,
    this.aadhaar,
    this.emergencyContact,
    this.bloodGroup,
    this.photoPath,
    this.notes,
    this.archivedAt,
  });

  final int id;
  final String workerCode, name, status, joinedOn, createdAt;
  final String? mobile, address, aadhaar, emergencyContact, bloodGroup, photoPath, notes, archivedAt;
  final double dailyWage, overtimeRate;

  bool get isArchived => status == 'archived';

  factory Worker.fromMap(Map<String, Object?> map) => Worker(
    id: map['id'] as int,
    workerCode: map['worker_code'] as String,
    name: map['name'] as String,
    mobile: map['mobile'] as String?,
    address: map['address'] as String?,
    aadhaar: map['aadhaar'] as String?,
    emergencyContact: map['emergency_contact'] as String?,
    bloodGroup: map['blood_group'] as String?,
    photoPath: map['photo_path'] as String?,
    joinedOn: map['joined_on'] as String,
    dailyWage: (map['daily_wage'] as num).toDouble(),
    overtimeRate: (map['overtime_rate'] as num).toDouble(),
    status: map['status'] as String,
    notes: map['notes'] as String?,
    archivedAt: map['archived_at'] as String?,
    createdAt: map['created_at'] as String,
  );
}

class WorkerInput {
  const WorkerInput({
    required this.name,
    required this.joinedOn,
    required this.dailyWage,
    required this.overtimeRate,
    this.mobile,
    this.address,
    this.aadhaar,
    this.emergencyContact,
    this.bloodGroup,
    this.photoPath,
    this.notes,
  });

  final String name, joinedOn;
  final double dailyWage, overtimeRate;
  final String? mobile, address, aadhaar, emergencyContact, bloodGroup, photoPath, notes;

  Map<String, Object?> toMap() => <String, Object?>{
    'name': name.trim(), 'mobile': _clean(mobile), 'address': _clean(address),
    'aadhaar': _clean(aadhaar), 'emergency_contact': _clean(emergencyContact),
    'blood_group': _clean(bloodGroup), 'photo_path': _clean(photoPath),
    'joined_on': joinedOn, 'daily_wage': dailyWage, 'overtime_rate': overtimeRate,
    'notes': _clean(notes),
  };

  static String? _clean(String? value) {
    final String trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

class WorkerFilter {
  const WorkerFilter({this.query = '', this.status = WorkerStatus.active});
  final String query;
  final WorkerStatus status;
}

enum WorkerStatus { active, archived, all }

class WorkerNotFoundException implements Exception {
  final Object? id;

  WorkerNotFoundException([this.id]);

  @override
  String toString() => 'Worker not found: $id';
}

class DuplicateMobileException implements Exception {
  final String mobile;

  DuplicateMobileException(this.mobile);

  @override
  String toString() => 'Duplicate mobile number: $mobile';
}

class DuplicateAadhaarException implements Exception {
  final String? aadhaar;

  DuplicateAadhaarException([this.aadhaar]);

  @override
  String toString() =>
      aadhaar == null
          ? 'Duplicate Aadhaar number'
          : 'Duplicate Aadhaar number: $aadhaar';
}
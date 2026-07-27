class Site {
  const Site({required this.id, required this.name, required this.status, required this.createdAt, this.clientName, this.address, this.startDate, this.endDate, this.description});
  final int id;
  final String name, status, createdAt;
  final String? clientName, address, startDate, endDate, description;

  factory Site.fromMap(Map<String, Object?> map) => Site(id: map['id'] as int, name: map['name'] as String, clientName: map['client_name'] as String?, address: map['address'] as String?, status: map['status'] as String, startDate: map['start_date'] as String?, endDate: map['end_date'] as String?, description: map['description'] as String?, createdAt: map['created_at'] as String);
}

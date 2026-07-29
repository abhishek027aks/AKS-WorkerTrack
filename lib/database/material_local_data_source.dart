import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/material_issue.dart';
import 'package:intl/intl.dart';

class MaterialLocalDataSource {
  MaterialLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  static String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
  static String? _formatDateNullable(DateTime? date) => date == null ? null : _formatDate(date);

  Future<List<MaterialIssueWithNames>> getIssues({int? siteId}) async {
    final db = await _appDatabase.database;

    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (siteId != null) {
      where.add('mi.${MaterialTable.siteId} = ?');
      args.add(siteId);
    }

    final rows = await db.rawQuery('''
      SELECT mi.*, w.name AS worker_name, s.name AS site_name
      FROM ${MaterialTable.table} mi
      LEFT JOIN workers w ON w.id = mi.${MaterialTable.workerId}
      LEFT JOIN sites s ON s.id = mi.${MaterialTable.siteId}
      ${where.isNotEmpty ? 'WHERE ${where.join(' AND ')}' : ''}
      ORDER BY mi.${MaterialTable.issueDate} DESC, mi.${MaterialTable.id} DESC
    ''', args);

    return rows
        .map((row) => MaterialIssueWithNames(
              issue: MaterialIssue.fromMap(row),
              workerName: row['worker_name'] as String?,
              siteName: row['site_name'] as String?,
            ))
        .toList();
  }

  Future<int> addIssue(MaterialIssueInput input) async {
    final db = await _appDatabase.database;
    return db.insert(MaterialTable.table, <String, Object?>{
      MaterialTable.workerId: input.workerId,
      MaterialTable.siteId: input.siteId,
      MaterialTable.materialName: input.materialName,
      MaterialTable.quantity: input.quantity,
      MaterialTable.issueDate: _formatDate(input.issueDate),
      MaterialTable.returnDate: _formatDateNullable(input.returnDate),
      MaterialTable.status: input.status.value,
      MaterialTable.notes: input.notes,
      MaterialTable.createdAt: DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateIssue(int id, MaterialIssueInput input) async {
    final db = await _appDatabase.database;
    await db.update(
      MaterialTable.table,
      <String, Object?>{
        MaterialTable.workerId: input.workerId,
        MaterialTable.siteId: input.siteId,
        MaterialTable.materialName: input.materialName,
        MaterialTable.quantity: input.quantity,
        MaterialTable.issueDate: _formatDate(input.issueDate),
        MaterialTable.returnDate: _formatDateNullable(input.returnDate),
        MaterialTable.status: input.status.value,
        MaterialTable.notes: input.notes,
      },
      where: '${MaterialTable.id} = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteIssue(int id) async {
    final db = await _appDatabase.database;
    await db.delete(MaterialTable.table, where: '${MaterialTable.id} = ?', whereArgs: <Object?>[id]);
  }

  Future<void> markReturned(int id, DateTime returnDate) async {
    final db = await _appDatabase.database;
    await db.update(
      MaterialTable.table,
      <String, Object?>{
        MaterialTable.status: MaterialStatus.returned.value,
        MaterialTable.returnDate: _formatDate(returnDate),
      },
      where: '${MaterialTable.id} = ?',
      whereArgs: <Object?>[id],
    );
  }
}

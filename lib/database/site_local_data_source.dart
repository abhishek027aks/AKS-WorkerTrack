import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/site.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

class SiteLocalDataSource {
  SiteLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  static String? _formatDate(DateTime? date) => date == null ? null : DateFormat('yyyy-MM-dd').format(date);

  Future<List<SiteWithWorkerCount>> getSites() async {
    final db = await _appDatabase.database;

    final rows = await db.rawQuery('''
      SELECT s.*, COUNT(sw.worker_id) AS worker_count
      FROM ${SiteTable.table} s
      LEFT JOIN site_workers sw ON sw.site_id = s.id
      GROUP BY s.id
      ORDER BY s.${SiteTable.status} = 'active' DESC, s.name COLLATE NOCASE
    ''');

    return rows
        .map((row) => SiteWithWorkerCount(
              site: Site.fromMap(row),
              workerCount: (row['worker_count'] as num?)?.toInt() ?? 0,
            ))
        .toList();
  }

  Future<int> addSite(SiteInput input) async {
    final db = await _appDatabase.database;
    return db.insert(SiteTable.table, <String, Object?>{
      SiteTable.name: input.name,
      SiteTable.clientName: input.clientName,
      SiteTable.address: input.address,
      SiteTable.status: input.status.value,
      SiteTable.startDate: _formatDate(input.startDate),
      SiteTable.endDate: _formatDate(input.endDate),
      SiteTable.description: input.description,
      SiteTable.createdAt: DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateSite(int id, SiteInput input) async {
    final db = await _appDatabase.database;
    await db.update(
      SiteTable.table,
      <String, Object?>{
        SiteTable.name: input.name,
        SiteTable.clientName: input.clientName,
        SiteTable.address: input.address,
        SiteTable.status: input.status.value,
        SiteTable.startDate: _formatDate(input.startDate),
        SiteTable.endDate: _formatDate(input.endDate),
        SiteTable.description: input.description,
      },
      where: '${SiteTable.id} = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteSite(int id) async {
    final db = await _appDatabase.database;
    await db.delete(SiteTable.table, where: '${SiteTable.id} = ?', whereArgs: <Object?>[id]);
  }

  // --- Worker assignment (site_workers junction table) ---

  Future<List<Worker>> getAssignedWorkers(int siteId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT w.*
      FROM workers w
      JOIN site_workers sw ON sw.worker_id = w.id
      WHERE sw.site_id = ?
      ORDER BY w.name COLLATE NOCASE
    ''', <Object?>[siteId]);
    return rows.map(Worker.fromMap).toList();
  }

  Future<void> assignWorker(int siteId, int workerId) async {
    final db = await _appDatabase.database;
    await db.insert(
      'site_workers',
      <String, Object?>{
        'site_id': siteId,
        'worker_id': workerId,
        'assigned_on': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> unassignWorker(int siteId, int workerId) async {
    final db = await _appDatabase.database;
    await db.delete(
      'site_workers',
      where: 'site_id = ? AND worker_id = ?',
      whereArgs: <Object?>[siteId, workerId],
    );
  }
}

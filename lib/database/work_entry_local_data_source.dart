import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/work_entry.dart';
import 'package:intl/intl.dart';

class WorkEntryLocalDataSource {
  WorkEntryLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  static String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  Future<List<WorkEntryWithNames>> getEntries({int? workerId, int? siteId, DateTime? from, DateTime? to}) async {
    final db = await _appDatabase.database;

    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (workerId != null) {
      where.add('we.${WorkEntryTable.workerId} = ?');
      args.add(workerId);
    }
    if (siteId != null) {
      where.add('we.${WorkEntryTable.siteId} = ?');
      args.add(siteId);
    }
    if (from != null) {
      where.add('we.${WorkEntryTable.entryDate} >= ?');
      args.add(_formatDate(from));
    }
    if (to != null) {
      where.add('we.${WorkEntryTable.entryDate} <= ?');
      args.add(_formatDate(to));
    }

    final rows = await db.rawQuery('''
      SELECT we.*, w.name AS worker_name, w.worker_code AS worker_code, s.name AS site_name
      FROM ${WorkEntryTable.table} we
      JOIN workers w ON w.id = we.${WorkEntryTable.workerId}
      LEFT JOIN sites s ON s.id = we.${WorkEntryTable.siteId}
      ${where.isNotEmpty ? 'WHERE ${where.join(' AND ')}' : ''}
      ORDER BY we.${WorkEntryTable.entryDate} DESC, we.${WorkEntryTable.id} DESC
    ''', args);

    return rows
        .map((row) => WorkEntryWithNames(
              entry: WorkEntry.fromMap(row),
              workerName: row['worker_name'] as String,
              workerCode: row['worker_code'] as String,
              siteName: row['site_name'] as String?,
            ))
        .toList();
  }

  Future<int> addEntry(WorkEntryInput input) async {
    final db = await _appDatabase.database;
    return db.insert(WorkEntryTable.table, <String, Object?>{
      WorkEntryTable.workerId: input.workerId,
      WorkEntryTable.siteId: input.siteId,
      WorkEntryTable.entryDate: _formatDate(input.date),
      WorkEntryTable.description: input.description,
      WorkEntryTable.quantity: input.quantity,
      WorkEntryTable.workValue: input.workValue,
      WorkEntryTable.notes: input.notes,
      WorkEntryTable.createdAt: DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateEntry(int id, WorkEntryInput input) async {
    final db = await _appDatabase.database;
    await db.update(
      WorkEntryTable.table,
      <String, Object?>{
        WorkEntryTable.workerId: input.workerId,
        WorkEntryTable.siteId: input.siteId,
        WorkEntryTable.entryDate: _formatDate(input.date),
        WorkEntryTable.description: input.description,
        WorkEntryTable.quantity: input.quantity,
        WorkEntryTable.workValue: input.workValue,
        WorkEntryTable.notes: input.notes,
      },
      where: '${WorkEntryTable.id} = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteEntry(int id) async {
    final db = await _appDatabase.database;
    await db.delete(WorkEntryTable.table, where: '${WorkEntryTable.id} = ?', whereArgs: <Object?>[id]);
  }
}

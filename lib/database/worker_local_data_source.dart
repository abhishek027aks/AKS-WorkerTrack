import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/worker.dart';

class WorkerLocalDataSource {
  WorkerLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  Future<List<Worker>> getWorkers(WorkerFilter filter) async {
    final db = await _appDatabase.database;
    final List<String> where = <String>[];
    final List<Object?> arguments = <Object?>[];
    if (filter.status != WorkerStatus.all) {
      where.add('status = ?');
      arguments.add(filter.status == WorkerStatus.active ? 'active' : 'archived');
    }
    final String query = filter.query.trim();
    if (query.isNotEmpty) {
      where.add('(name LIKE ? OR worker_code LIKE ? OR mobile LIKE ?)');
      final String term = '%$query%';
      arguments.addAll(<String>[term, term, term]);
    }
    final rows = await db.query('workers', where: where.isEmpty ? null : where.join(' AND '), whereArgs: arguments, orderBy: 'status ASC, name COLLATE NOCASE ASC');
    return rows.map(Worker.fromMap).toList();
  }

  Future<Worker?> getWorker(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query('workers', where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    return rows.isEmpty ? null : Worker.fromMap(rows.single);
  }

  Future<Worker> addWorker(WorkerInput input) async {
    final db = await _appDatabase.database;
    return db.transaction<Worker>((txn) async {
      final codeRows = await txn.rawQuery("SELECT MAX(CAST(SUBSTR(worker_code, 3) AS INTEGER)) AS last_code FROM workers");
      final int next = ((codeRows.single['last_code'] as num?)?.toInt() ?? 1000) + 1;
      final int id = await txn.insert('workers', <String, Object?>{...input.toMap(), 'worker_code': 'W-$next', 'status': 'active', 'created_at': DateTime.now().toIso8601String()});
      final rows = await txn.query('workers', where: 'id = ?', whereArgs: <Object?>[id]);
      return Worker.fromMap(rows.single);
    });
  }

  Future<Worker> updateWorker(int id, WorkerInput input) async {
    final db = await _appDatabase.database;
    final int changed = await db.update('workers', input.toMap(), where: 'id = ?', whereArgs: <Object?>[id]);
    if (changed != 1) throw StateError('Worker was not found.');
    return (await getWorker(id))!;
  }

  Future<void> setArchived(int id, bool archived) async {
    final db = await _appDatabase.database;
    final changed = await db.update('workers', <String, Object?>{'status': archived ? 'archived' : 'active', 'archived_at': archived ? DateTime.now().toIso8601String() : null}, where: 'id = ?', whereArgs: <Object?>[id]);
    if (changed != 1) throw StateError('Worker was not found.');
  }

  Future<void> deleteWorker(int id) async {
    final db = await _appDatabase.database;
    final changed = await db.delete('workers', where: 'id = ?', whereArgs: <Object?>[id]);
    if (changed != 1) throw StateError('Worker was not found.');
  }
}

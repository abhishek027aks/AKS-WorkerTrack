import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/advance.dart';
import 'package:intl/intl.dart';

class AdvanceLocalDataSource {
  AdvanceLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  static String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// Ledger view: every advance joined with the worker's name/code, newest first.
  /// [workerId] narrows to a single worker; leave null for the full ledger.
  Future<List<AdvanceWithWorker>> getAdvances({int? workerId}) async {
    final db = await _appDatabase.database;

    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (workerId != null) {
      where.add('adv.${AdvanceTable.workerId} = ?');
      args.add(workerId);
    }

    final rows = await db.rawQuery('''
      SELECT adv.*, w.name AS worker_name, w.worker_code AS worker_code
      FROM ${AdvanceTable.table} adv
      JOIN workers w ON w.id = adv.${AdvanceTable.workerId}
      ${where.isNotEmpty ? 'WHERE ${where.join(' AND ')}' : ''}
      ORDER BY adv.${AdvanceTable.advanceDate} DESC, adv.${AdvanceTable.id} DESC
    ''', args);

    return rows
        .map((row) => AdvanceWithWorker(
              advance: Advance.fromMap(row),
              workerName: row['worker_name'] as String,
              workerCode: row['worker_code'] as String,
            ))
        .toList();
  }

  Future<int> addAdvance(AdvanceInput input) async {
    final db = await _appDatabase.database;
    return db.insert(AdvanceTable.table, <String, Object?>{
      AdvanceTable.workerId: input.workerId,
      AdvanceTable.advanceDate: _formatDate(input.date),
      AdvanceTable.amount: input.amount,
      AdvanceTable.reason: input.reason,
      AdvanceTable.notes: input.notes,
      AdvanceTable.createdAt: DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateAdvance(int id, AdvanceInput input) async {
    final db = await _appDatabase.database;
    await db.update(
      AdvanceTable.table,
      <String, Object?>{
        AdvanceTable.workerId: input.workerId,
        AdvanceTable.advanceDate: _formatDate(input.date),
        AdvanceTable.amount: input.amount,
        AdvanceTable.reason: input.reason,
        AdvanceTable.notes: input.notes,
      },
      where: '${AdvanceTable.id} = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteAdvance(int id) async {
    final db = await _appDatabase.database;
    await db.delete(AdvanceTable.table, where: '${AdvanceTable.id} = ?', whereArgs: <Object?>[id]);
  }

  /// Sum of every advance ever given to a worker — used by the financial summary.
  Future<double> getTotalAdvances(int workerId) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(${AdvanceTable.amount}), 0) AS total FROM ${AdvanceTable.table} WHERE ${AdvanceTable.workerId} = ?',
      <Object?>[workerId],
    );
    return (result.first['total'] as num).toDouble();
  }
}

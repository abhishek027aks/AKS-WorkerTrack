import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/exceptions/worker_exceptions.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:sqflite/sqflite.dart';

/// Helper result structure for building dynamic WHERE clauses.
class _FilterResult {
  _FilterResult(this.where, this.arguments);

  final List<String> where;
  final List<Object?> arguments;

  String? get whereClause => where.isEmpty ? null : where.join(' AND ');
}

class WorkerLocalDataSource {
  WorkerLocalDataSource(this._appDatabase);
  final AppDatabase _appDatabase;

  // Code generation standards (e.g., WRK-000001)
  static const String _codePrefix = 'WRK-';
  static const int _codePadLength = 6;

  // Format code helper
  String _formatWorkerCode(int nextNumber) {
    return '$_codePrefix${nextNumber.toString().padLeft(_codePadLength, '0')}';
  }

  /// 1. Extracted Worker Code Generator Helper
  /// Reusable across addWorker() and insertWorkers() using any DatabaseExecutor (DB or Transaction).
  Future<String> _generateNextWorkerCode(DatabaseExecutor executor) async {
    final codeRows = await executor.rawQuery(
      'SELECT MAX(CAST(SUBSTR(${WorkerTable.workerCode}, ${_codePrefix.length + 1}) AS INTEGER)) AS last_code FROM ${WorkerTable.table}',
    );
    final int next =
        ((codeRows.single['last_code'] as num?)?.toInt() ?? 1000) + 1;
    return _formatWorkerCode(next);
  }

  // Private helper to extract common WHERE logic between getWorkers & countWorkers
  _FilterResult _buildWhereClause(WorkerFilter filter) {
    final List<String> where = <String>[];
    final List<Object?> arguments = <Object?>[];

    if (filter.statuses.isNotEmpty) {
      final placeholders =
          List.filled(filter.statuses.length, '?').join(',');
      where.add('${WorkerTable.status} IN ($placeholders)');
      arguments.addAll(filter.statuses.map((e) => e.value));
    }

    final String query = filter.query.trim();
    if (query.isNotEmpty) {
      where.add(
        '(${WorkerTable.name} LIKE ? OR ${WorkerTable.workerCode} LIKE ? OR ${WorkerTable.mobile} LIKE ?)',
      );
      final String term = '%$query%';
      arguments.addAll(<String>[term, term, term]);
    }

    return _FilterResult(where, arguments);
  }

  // Fetch Workers with dynamic filtering, sorting, and pagination
  Future<List<Worker>> getWorkers(
    WorkerFilter filter, {
    int? limit,
    int? offset,
  }) async {
    try {
      final db = await _appDatabase.database;
      final filterResult = _buildWhereClause(filter);

      String orderBy = switch (filter.sortBy) {
        WorkerSortBy.name => '${WorkerTable.name} COLLATE NOCASE',
        WorkerSortBy.dailyWage => WorkerTable.dailyWage,
        WorkerSortBy.createdDate => WorkerTable.createdAt,
        WorkerSortBy.joinedDate => WorkerTable.joinedOn,
        WorkerSortBy.status => WorkerTable.status,
      };
      orderBy += filter.sortOrder == SortOrder.ascending ? ' ASC' : ' DESC';

      final rows = await db.query(
        WorkerTable.table,
        where: filterResult.whereClause,
        whereArgs: filterResult.arguments,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );

      return rows.map(Worker.fromMap).toList();
    } catch (_) {
      rethrow;
    }
  }

  // Count workers for dashboards and reports
  Future<int> countWorkers({WorkerFilter? filter}) async {
    try {
      final db = await _appDatabase.database;
      if (filter == null) {
        final result = await db.rawQuery(
          'SELECT COUNT(1) FROM ${WorkerTable.table}',
        );
        return Sqflite.firstIntValue(result) ?? 0;
      }

      final filterResult = _buildWhereClause(filter);

      final result = await db.query(
        WorkerTable.table,
        columns: ['COUNT(1) as total'],
        where: filterResult.whereClause,
        whereArgs: filterResult.arguments,
      );

      return Sqflite.firstIntValue(result) ?? 0;
    } catch (_) {
      rethrow;
    }
  }

  // Fetch Single Worker Methods
  Future<Worker?> getWorkerById(int id) async {
    try {
      final db = await _appDatabase.database;
      final rows = await db.query(
        WorkerTable.table,
        where: '${WorkerTable.id} = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      return rows.isEmpty ? null : Worker.fromMap(rows.single);
    } catch (_) {
      rethrow;
    }
  }

  Future<Worker?> getWorkerByCode(String code) async {
    try {
      final db = await _appDatabase.database;
      final rows = await db.query(
        WorkerTable.table,
        where: '${WorkerTable.workerCode} = ?',
        whereArgs: <Object?>[code],
        limit: 1,
      );
      return rows.isEmpty ? null : Worker.fromMap(rows.single);
    } catch (_) {
      rethrow;
    }
  }

  // Duplicate Check Methods
  Future<bool> workerCodeExists(String code) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(1) FROM ${WorkerTable.table} WHERE ${WorkerTable.workerCode} = ?',
      [code],
    );
    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  Future<bool> mobileExists(String mobile) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(1) FROM ${WorkerTable.table} WHERE ${WorkerTable.mobile} = ?',
      [mobile],
    );
    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  Future<bool> mobileExistsExcept(String mobile, int excludeId) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(1) FROM ${WorkerTable.table} WHERE ${WorkerTable.mobile} = ? AND ${WorkerTable.id} != ?',
      [mobile, excludeId],
    );
    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  Future<bool> aadhaarExists(String aadhaar) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(1) FROM ${WorkerTable.table} WHERE ${WorkerTable.aadhaar} = ?',
      [aadhaar],
    );
    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  Future<bool> aadhaarExistsExcept(String aadhaar, int excludeId) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      'SELECT COUNT(1) FROM ${WorkerTable.table} WHERE ${WorkerTable.aadhaar} = ? AND ${WorkerTable.id} != ?',
      [aadhaar, excludeId],
    );
    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  // Add Worker using shared code generator
  Future<Worker> addWorker(WorkerInput input) async {
    try {
      if (input.mobile != null && input.mobile!.isNotEmpty) {
        if (await mobileExists(input.mobile!)) {
          throw DuplicateMobileException(input.mobile!);
        }
      }

      if (input.aadhaar != null && input.aadhaar!.isNotEmpty) {
        if (await aadhaarExists(input.aadhaar!)) {
          throw DuplicateAadhaarException();
        }
      }

      final db = await _appDatabase.database;

      return await db.transaction<Worker>((txn) async {
        final generatedCode = await _generateNextWorkerCode(txn);

        final int id = await txn.insert(
          WorkerTable.table,
          <String, Object?>{
            ...input.toMap(),
            WorkerTable.workerCode: generatedCode,
            WorkerTable.status: WorkerStatus.active.value,
            WorkerTable.createdAt: DateTime.now().toIso8601String(),
          },
        );

        final rows = await txn.query(
          WorkerTable.table,
          where: '${WorkerTable.id} = ?',
          whereArgs: <Object?>[id],
        );
        return Worker.fromMap(rows.single);
      });
    } catch (_) {
      rethrow;
    }
  }

  // Update Worker
  Future<Worker> updateWorker(int id, WorkerInput input) async {
    try {
      if (input.mobile != null && input.mobile!.isNotEmpty) {
        if (await mobileExistsExcept(input.mobile!, id)) {
          throw DuplicateMobileException(input.mobile!);
        }
      }

      if (input.aadhaar != null && input.aadhaar!.isNotEmpty) {
        if (await aadhaarExistsExcept(input.aadhaar!, id)) {
          throw DuplicateAadhaarException();
        }
      }

      final db = await _appDatabase.database;
      final int changed = await db.update(
        WorkerTable.table,
        input.toMap(),
        where: '${WorkerTable.id} = ?',
        whereArgs: <Object?>[id],
      );

      if (changed != 1) throw WorkerNotFoundException(id);
      return (await getWorkerById(id))!;
    } catch (_) {
      rethrow;
    }
  }

  // Archive / Restore / Hard Delete Methods
  Future<void> archiveWorker(int id) async {
    try {
      final db = await _appDatabase.database;
      final changed = await db.update(
        WorkerTable.table,
        <String, Object?>{
          WorkerTable.status: WorkerStatus.archived.value,
          WorkerTable.archivedAt: DateTime.now().toIso8601String(),
        },
        where: '${WorkerTable.id} = ?',
        whereArgs: <Object?>[id],
      );

      if (changed != 1) throw WorkerNotFoundException(id);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> restoreWorker(int id) async {
    try {
      final db = await _appDatabase.database;
      final changed = await db.update(
        WorkerTable.table,
        <String, Object?>{
          WorkerTable.status: WorkerStatus.active.value,
          WorkerTable.archivedAt: null,
        },
        where: '${WorkerTable.id} = ?',
        whereArgs: <Object?>[id],
      );

      if (changed != 1) throw WorkerNotFoundException(id);
    } catch (_) {
      rethrow;
    }
  }

  Future<void> hardDeleteWorker(int id) async {
    try {
      final db = await _appDatabase.database;
      final changed = await db.delete(
        WorkerTable.table,
        where: '${WorkerTable.id} = ?',
        whereArgs: <Object?>[id],
      );

      if (changed != 1) throw WorkerNotFoundException(id);
    } catch (_) {
      rethrow;
    }
  }

  // Batch Operations using shared code generator
  Future<List<int>> insertWorkers(List<WorkerInput> inputs) async {
    try {
      final Set<String> mobilesInBatch = {};
      final Set<String> aadhaarsInBatch = {};

      for (final input in inputs) {
        if (input.mobile != null && input.mobile!.isNotEmpty) {
          if (mobilesInBatch.contains(input.mobile) ||
              await mobileExists(input.mobile!)) {
            throw DuplicateMobileException(input.mobile!);
          }
          mobilesInBatch.add(input.mobile!);
        }

        if (input.aadhaar != null && input.aadhaar!.isNotEmpty) {
          if (aadhaarsInBatch.contains(input.aadhaar) ||
              await aadhaarExists(input.aadhaar!)) {
            throw DuplicateAadhaarException();
          }
          aadhaarsInBatch.add(input.aadhaar!);
        }
      }

      final db = await _appDatabase.database;
      final List<int> ids = [];

      await db.transaction((txn) async {
        String currentCode = await _generateNextWorkerCode(txn);
        int nextNumber = int.parse(currentCode.substring(_codePrefix.length));

        final batch = txn.batch();
        final now = DateTime.now().toIso8601String();

        for (final input in inputs) {
          batch.insert(WorkerTable.table, <String, Object?>{
            ...input.toMap(),
            WorkerTable.workerCode: _formatWorkerCode(nextNumber),
            WorkerTable.status: WorkerStatus.active.value,
            WorkerTable.createdAt: now,
          });
          nextNumber++;
        }

        final results = await batch.commit();
        ids.addAll(results.cast<int>());
      });

      return ids;
    } catch (_) {
      rethrow;
    }
  }

  /// Updates multiple workers atomically inside a transaction.
  Future<void> updateWorkers(Map<int, WorkerInput> inputs) async {
    try {
      final db = await _appDatabase.database;
      await db.transaction((txn) async {
        final batch = txn.batch();

        for (final entry in inputs.entries) {
          final id = entry.key;
          final input = entry.value;

          if (input.mobile != null && input.mobile!.isNotEmpty) {
            if (await mobileExistsExcept(input.mobile!, id)) {
              throw DuplicateMobileException(input.mobile!);
            }
          }

          if (input.aadhaar != null && input.aadhaar!.isNotEmpty) {
            if (await aadhaarExistsExcept(input.aadhaar!, id)) {
              throw DuplicateAadhaarException();
            }
          }

          batch.update(
            WorkerTable.table,
            input.toMap(),
            where: '${WorkerTable.id} = ?',
            whereArgs: [id],
          );
        }

        await batch.commit(noResult: true);
      });
    } catch (_) {
      rethrow;
    }
  }

  Future<void> archiveWorkers(List<int> ids) async {
    if (ids.isEmpty) return;
    try {
      final db = await _appDatabase.database;
      final placeholders = List.filled(ids.length, '?').join(',');

      await db.update(
        WorkerTable.table,
        <String, Object?>{
          WorkerTable.status: WorkerStatus.archived.value,
          WorkerTable.archivedAt: DateTime.now().toIso8601String(),
        },
        where: '${WorkerTable.id} IN ($placeholders)',
        whereArgs: ids,
      );
    } catch (_) {
      rethrow;
    }
  }

  Future<void> restoreWorkers(List<int> ids) async {
    if (ids.isEmpty) return;
    try {
      final db = await _appDatabase.database;
      final placeholders = List.filled(ids.length, '?').join(',');

      await db.update(
        WorkerTable.table,
        <String, Object?>{
          WorkerTable.status: WorkerStatus.active.value,
          WorkerTable.archivedAt: null,
        },
        where: '${WorkerTable.id} IN ($placeholders)',
        whereArgs: ids,
      );
    } catch (_) {
      rethrow;
    }
  }
}
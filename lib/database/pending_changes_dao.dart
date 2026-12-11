import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/planner_record.dart';

class PendingChange {
  const PendingChange(this.id, this.record, this.operation);

  final int id;
  final PlannerRecord record;
  final String operation;
}

class PendingChangesDao {
  static Future<void> create(Database db) => db.execute('''
    CREATE TABLE pending_changes (
      operation_id INTEGER PRIMARY KEY AUTOINCREMENT,
      collection TEXT NOT NULL,
      document_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      record_data TEXT NOT NULL,
      created_at TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending'
    )
  ''');

  Future<void> add(
    Transaction transaction,
    PlannerRecord record,
    String operation,
  ) async {
    await transaction.insert('pending_changes', {
      'collection': record.type.collection,
      'document_id': record.id,
      'operation': operation,
      'record_data': jsonEncode(record.toJson()),
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<PendingChange>> read(Database db) async {
    final rows = await db.query(
      'pending_changes',
      where: "status != 'rejected'",
      orderBy: 'operation_id',
    );
    return rows.map((row) {
      final type = RecordType.values.firstWhere(
        (type) => type.collection == row['collection'],
      );
      return PendingChange(
        row['operation_id'] as int,
        PlannerRecord.fromJson(
          row['document_id'] as String,
          type,
          jsonDecode(row['record_data'] as String) as Map<String, dynamic>,
        ),
        row['operation'] as String,
      );
    }).toList();
  }

  Future<void> acknowledge(Database db, PendingChange change) async {
    await db.delete(
      'pending_changes',
      where:
          "operation_id = ? OR (status = 'rejected' AND "
          "operation_id < ? AND collection = ? AND document_id = ?)",
      whereArgs: [
        change.id,
        change.id,
        change.record.type.collection,
        change.record.id,
      ],
    );
  }

  Future<void> clearRejected(
    Transaction transaction,
    PlannerRecord record,
  ) async {
    await transaction.delete(
      'pending_changes',
      where: "status = 'rejected' AND collection = ? AND document_id = ?",
      whereArgs: [record.type.collection, record.id],
    );
  }

  Future<int> rejectedCount(Database db) async =>
      Sqflite.firstIntValue(
        await db.rawQuery(
          "SELECT COUNT(*) FROM pending_changes WHERE status = 'rejected'",
        ),
      ) ??
      0;

  Future<void> retryRejected(Database db) async {
    await db.update('pending_changes', {
      'status': 'retry',
    }, where: "status = 'rejected'");
  }

  Future<void> markFailed(Database db, int id, {bool rejected = false}) async {
    await db.update(
      'pending_changes',
      {'status': rejected ? 'rejected' : 'retry'},
      where: 'operation_id = ?',
      whereArgs: [id],
    );
  }
}

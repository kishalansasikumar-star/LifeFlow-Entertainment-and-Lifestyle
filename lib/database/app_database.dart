import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/planner_record.dart';
import 'pending_changes_dao.dart';

class AppDatabase {
  AppDatabase(this.db);
  final Database db;
  final pending = PendingChangesDao();

  static Future<AppDatabase> open() async {
    final path = await getDatabasesPath();
    final database = await openDatabase(
      '$path/lifeflow.db',
      version: 1,
      onCreate: (db, _) async {
        for (final type in RecordType.values) {
          await db.execute(
            'CREATE TABLE ${type.collection} (id TEXT PRIMARY KEY, data TEXT NOT NULL)',
          );
        }
        await db.execute(
          'CREATE TABLE settings (name TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await PendingChangesDao.create(db);
      },
    );
    return AppDatabase(database);
  }

  Future<String> displayName() async {
    final rows = await db.query(
      'settings',
      where: 'name = ?',
      whereArgs: ['displayName'],
    );
    return rows.isEmpty ? '' : rows.first['value'] as String;
  }

  Future<void> setDisplayName(String value) async {
    await db.insert('settings', {
      'name': 'displayName',
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> bindOwner(String uid) => db.transaction((transaction) async {
    final rows = await transaction.query(
      'settings',
      where: 'name = ?',
      whereArgs: ['owner'],
      limit: 1,
    );
    if (rows.isNotEmpty) return rows.first['value'] == uid;
    await transaction.insert('settings', {'name': 'owner', 'value': uid});
    return true;
  });

  Future<List<PlannerRecord>> records(RecordType type) async {
    final rows = await db.query(type.collection);
    return rows
        .map(
          (row) => PlannerRecord.fromJson(
            row['id'] as String,
            type,
            jsonDecode(row['data'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<void> change(PlannerRecord record, String operation) =>
      db.transaction((transaction) async {
        await _apply(transaction, record, operation);
        await pending.add(transaction, record, operation);
      });

  Future<void> applyConfirmed(PlannerRecord record, String operation) =>
      db.transaction((transaction) async {
        await _apply(transaction, record, operation);
        await pending.clearRejected(transaction, record);
      });

  Future<void> _apply(
    Transaction transaction,
    PlannerRecord record,
    String operation,
  ) async {
    if (operation == 'delete') {
      await transaction.delete(
        record.type.collection,
        where: 'id = ?',
        whereArgs: [record.id],
      );
    } else {
      await _put(transaction, record);
    }
  }

  Future<void> replaceFromCloud(RecordType type, List<PlannerRecord> records) =>
      db.transaction((transaction) async {
        final queued = await transaction.query(
          'pending_changes',
          columns: ['document_id'],
          where: 'collection = ?',
          whereArgs: [type.collection],
        );
        final protected = queued
            .map((row) => row['document_id'] as String)
            .toSet();

        // Keep local edits and deletes while their operations are still queued.
        for (final row in await transaction.query(
          type.collection,
          columns: ['id'],
        )) {
          final id = row['id'] as String;
          if (!protected.contains(id)) {
            await transaction.delete(
              type.collection,
              where: 'id = ?',
              whereArgs: [id],
            );
          }
        }
        for (final record in records) {
          if (!protected.contains(record.id)) await _put(transaction, record);
        }
      });

  Future<void> _put(Transaction transaction, PlannerRecord record) async {
    await transaction.insert(record.type.collection, {
      'id': record.id,
      'data': jsonEncode(record.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

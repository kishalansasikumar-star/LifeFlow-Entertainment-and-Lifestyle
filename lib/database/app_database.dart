import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class AppDatabase {
  AppDatabase(this.database);

  final Database database;
  int revision = 0;

  static Future<AppDatabase> open() async {
    final file = path.join(await getDatabasesPath(), 'lifeflow.db');
    final database = await openDatabase(
      file,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE records (
            owner TEXT NOT NULL,
            collection TEXT NOT NULL,
            document_id TEXT NOT NULL,
            data TEXT NOT NULL,
            PRIMARY KEY (owner, collection, document_id)
          )
        ''');
        await database.execute('''
          CREATE TABLE pending_changes (
            sequence INTEGER PRIMARY KEY AUTOINCREMENT,
            operation_id TEXT NOT NULL UNIQUE,
            owner TEXT NOT NULL,
            collection TEXT NOT NULL,
            document_id TEXT NOT NULL,
            operation TEXT NOT NULL,
            data TEXT,
            created_at TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending'
          )
        ''');
        await database.execute('''
          CREATE INDEX pending_records
          ON pending_changes (owner, collection, document_id)
        ''');
      },
    );
    return AppDatabase(database);
  }

  Future<List<Map<String, dynamic>>> read(
    String owner,
    String collection,
  ) async {
    final rows = await database.query(
      'records',
      where: 'owner = ? AND collection = ?',
      whereArgs: [owner, collection],
    );
    return rows
        .map(
          (row) => {
            ...jsonDecode(row['data'] as String) as Map<String, dynamic>,
            'id': row['document_id'] as String,
          },
        )
        .toList();
  }

  Future<void> change({
    required String owner,
    required String collection,
    required String documentId,
    required String operation,
    Map<String, dynamic>? data,
  }) async {
    final encoded = data == null ? null : jsonEncode(data);
    final key = [owner, collection, documentId];

    // Commit the visible change and its sync operation together.
    await database.transaction((transaction) async {
      if (operation == 'delete') {
        await transaction.delete(
          'records',
          where: 'owner = ? AND collection = ? AND document_id = ?',
          whereArgs: key,
        );
      } else {
        await transaction.insert('records', {
          'owner': owner,
          'collection': collection,
          'document_id': documentId,
          'data': encoded,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await transaction.insert('pending_changes', {
        'operation_id': const Uuid().v4(),
        'owner': owner,
        'collection': collection,
        'document_id': documentId,
        'operation': operation,
        'data': encoded,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      revision++;
    });
  }

  Future<void> replaceFromCloud({
    required String owner,
    required String collection,
    required int expectedRevision,
    required List<Map<String, dynamic>> records,
  }) async {
    await database.transaction((transaction) async {
      // Discard a response that was fetched while a local write was committed.
      if (revision != expectedRevision) return;
      final key = [owner, collection];
      final pending = await transaction.query(
        'pending_changes',
        where: 'owner = ? AND collection = ?',
        whereArgs: key,
        limit: 1,
      );
      if (pending.isNotEmpty) return;
      await transaction.delete(
        'records',
        where: 'owner = ? AND collection = ?',
        whereArgs: key,
      );
      for (final record in records) {
        await transaction.insert('records', {
          'owner': owner,
          'collection': collection,
          'document_id': record['id'],
          'data': jsonEncode(record),
        });
      }
    });
  }
}

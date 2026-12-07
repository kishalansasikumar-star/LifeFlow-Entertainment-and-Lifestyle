import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/database/app_database.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory directory;
  late AppDatabase local;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final parent = await Directory('build/test_databases')
        .create(recursive: true);
    directory = await parent.createTemp('lifeflow_');
    await databaseFactory.setDatabasesPath(directory.absolute.path);
    local = await AppDatabase.open();
  });

  tearDown(() async {
    await local.db.close();
    await databaseFactory.deleteDatabase(
      '${directory.absolute.path}/lifeflow.db',
    );
    await directory.delete();
  });

  test(
    'Planner, habits and expenses support offline CRUD after reopening',
    () async {
      const types = [RecordType.activity, RecordType.habit, RecordType.expense];
      for (final type in types) {
        await local.change(
          PlannerRecord('id', type, {'title': 'Added'}),
          'create',
        );
        expect((await local.records(type)).single.title, 'Added');
        await local.change(
          PlannerRecord('id', type, {'title': 'Edited'}),
          'update',
        );
      }
      await local.db.close();
      local = await AppDatabase.open();
      for (final type in types) {
        final record = (await local.records(type)).single;
        expect(record.title, 'Edited');
        await local.change(record, 'delete');
        expect(await local.records(type), isEmpty);
      }
      expect(await local.pending.read(local.db), hasLength(9));
    },
  );

  test('A pending delete survives restart and cloud refresh', () async {
    const record = PlannerRecord('walk', RecordType.activity, {
      'title': 'Evening walk',
    });
    await local.replaceFromCloud(RecordType.activity, [record]);
    await local.change(record, 'delete');
    await local.db.close();
    local = await AppDatabase.open();
    await local.replaceFromCloud(RecordType.activity, [record]);

    final delete = (await local.pending.read(local.db)).single;
    expect(delete.operation, 'delete');
    expect(await local.records(RecordType.activity), isEmpty);
    await local.pending.markFailed(local.db, delete.id);
    expect(await local.pending.read(local.db), hasLength(1));
    await local.pending.acknowledge(local.db, delete.id);
    expect(await local.pending.read(local.db), isEmpty);
  });

  test('Changing Wednesday completion leaves Monday history intact', () async {
    final monday = DateTime(2026, 12, 7);
    final wednesday = dayAfter(monday, 2);
    final first = PlannerRecord(
      habitCompletionId('read', monday),
      RecordType.completion,
      {'habitId': 'read', 'date': dateKey(monday)},
    );
    final second = PlannerRecord(
      habitCompletionId('read', wednesday),
      RecordType.completion,
      {'habitId': 'read', 'date': dateKey(wednesday)},
    );
    await local.change(first, 'create');
    await local.change(second, 'create');
    await local.change(second, 'delete');
    await local.db.close();
    local = await AppDatabase.open();

    expect((await local.records(RecordType.completion)).single.id, first.id);
  });
}

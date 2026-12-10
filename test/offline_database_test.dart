import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/database/app_database.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:lifeflow/repositories/planner_repository.dart';
import 'package:lifeflow/services/connectivity_service.dart';
import 'package:lifeflow/services/firestore_api_service.dart';
import 'package:lifeflow/services/sync_service.dart';
import 'package:lifeflow/viewmodels/planner_viewmodel.dart';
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

  test(
    'An online save reaches Firestore before updating the local copy',
    () async {
      final gateway = _TestSyncService((record, operation) async {
        expect(operation, 'create');
        expect(await local.records(record.type), isEmpty);
        expect(await local.pending.read(local.db), isEmpty);
      });
      final model = PlannerViewModel(
        PlannerRepository(local),
        gateway,
        ConnectivityService(),
      )..online = true;
      addTearDown(model.dispose);

      await model.save(RecordType.activity, {'title': 'Walk'});

      expect(gateway.calls, 1);
      expect(model.records(RecordType.activity).single.title, 'Walk');
      expect(model.pendingCount, 0);
    },
  );

  test(
    'Offline saves and timeouts queue changes, but permission errors do not',
    () async {
      String? attemptedId;
      Object failure = TimeoutException('Connection lost');
      final gateway = _TestSyncService((record, operation) async {
        attemptedId = record.id;
        throw failure;
      });
      final model = PlannerViewModel(
        PlannerRepository(local),
        gateway,
        ConnectivityService(),
      );
      addTearDown(model.dispose);

      await model.save(RecordType.activity, {'title': 'Offline walk'});
      expect(gateway.calls, 0);
      model.online = true;
      await model.save(RecordType.activity, {'title': 'Interrupted save'});
      final queued = await local.pending.read(local.db);
      expect(queued.last.record.id, attemptedId);
      expect(model.pendingCount, 2);

      failure = const FirestoreRequestException(403);
      await expectLater(
        model.save(RecordType.activity, {'title': 'Denied save'}),
        throwsA(isA<FirestoreRequestException>()),
      );
      expect(model.pendingCount, 2);
      expect(model.records(RecordType.activity), hasLength(2));
    },
  );
}

class _TestSyncService implements SyncService {
  _TestSyncService(this.write);

  final Future<void> Function(PlannerRecord, String) write;
  int calls = 0;

  @override
  Future<void> saveOnline(PlannerRecord record, String operation) {
    calls++;
    return write(record, operation);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

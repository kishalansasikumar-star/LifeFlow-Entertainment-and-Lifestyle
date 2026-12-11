import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/database/app_database.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:lifeflow/repositories/planner_repository.dart';
import 'package:lifeflow/services/connectivity_service.dart';
import 'package:lifeflow/services/firebase_auth_service.dart';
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
    await local.pending.acknowledge(local.db, delete);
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

  test('Online saves finish locally while Firestore is still busy', () async {
    final uploadStarted = Completer<void>();
    final finishUpload = Completer<void>();
    final api = _QueueTestApi()
      ..beforeWrite = (record) async {
        if (!uploadStarted.isCompleted) uploadStarted.complete();
        await finishUpload.future;
      };
    final model = PlannerViewModel(
      PlannerRepository(local),
      SyncService(local, api),
      ConnectivityService(),
    )..online = true;
    addTearDown(model.dispose);

    try {
      expect(await model.save(RecordType.activity, {'title': 'Walk'}), isTrue);
      await uploadStarted.future;
      expect(model.records(RecordType.activity).single.title, 'Walk');
      final record = (await local.records(RecordType.activity)).single;
      expect((await local.pending.read(local.db)).single.record.id, record.id);

      await model.save(RecordType.activity, {
        'title': 'Long walk',
      }, id: record.id);
      expect(model.records(RecordType.activity).single.title, 'Long walk');
      expect(model.pendingCount, 2);
    } finally {
      finishUpload.complete();
      await model.sync();
    }
    expect(api.writes, hasLength(2));
    expect(model.records(RecordType.activity).single.title, 'Long walk');
    expect(model.pendingCount, 0);
  });

  test('Offline saves and timed-out uploads keep the local change', () async {
    final api = _QueueTestApi()
      ..beforeWrite = (_) async => throw TimeoutException('Connection lost');
    final model = PlannerViewModel(
      PlannerRepository(local),
      SyncService(local, api),
      ConnectivityService(),
    );
    addTearDown(model.dispose);

    expect(await model.save(RecordType.activity, {'title': 'Walk'}), isTrue);
    expect(api.writes, isEmpty);
    final id = model.records(RecordType.activity).single.id;
    model.online = true;

    await model.sync();

    expect(api.writes, [id]);
    expect((await local.pending.read(local.db)).single.record.id, id);
    expect(model.pendingCount, 1);
    expect(model.syncError, contains('timed out'));
    expect(model.records(RecordType.activity).single.title, 'Walk');
  });

  test(
    'A rejected queue entry does not block newer saves or lose local data',
    () async {
      const rejected = PlannerRecord('rejected', RecordType.activity, {
        'title': 'Keep locally',
      });
      const queued = PlannerRecord('queued', RecordType.activity, {
        'title': 'Queued',
      });
      const online = PlannerRecord('online', RecordType.activity, {
        'title': 'Online',
      });
      await local.change(rejected, 'create');
      await local.change(queued, 'create');

      final api = _QueueTestApi();
      final service = SyncService(local, api);
      await local.change(online, 'create');
      await service.synchronise();

      expect(api.writes, ['rejected', 'queued', 'online']);
      expect(await local.pending.read(local.db), isEmpty);
      expect(await local.pending.rejectedCount(local.db), 1);

      await service.synchronise();
      expect(api.writes, ['rejected', 'queued', 'online']);
      expect(
        (await local.records(RecordType.activity))
            .any((record) => record.id == rejected.id),
        isTrue,
      );

      api.reject = false;
      await service.synchronise(retryRejected: true);
      expect(api.writes.last, rejected.id);
      expect(await local.pending.rejectedCount(local.db), 0);
    },
  );

  test('Confirming a newer queued edit clears an older rejection', () async {
    const original = PlannerRecord('rejected', RecordType.activity, {
      'title': 'Old',
    });
    const corrected = PlannerRecord('rejected', RecordType.activity, {
      'title': 'Corrected',
    });
    await local.change(original, 'create');
    await local.change(corrected, 'update');
    final api = _QueueTestApi();

    await SyncService(local, api).synchronise();

    expect(api.writes, [original.id, corrected.id]);
    expect(await local.pending.rejectedCount(local.db), 0);
    expect(
      (await local.records(RecordType.activity)).single.title,
      'Corrected',
    );
  });
}

class _QueueTestApi extends FirestoreApiService {
  _QueueTestApi() : super(_QueueTestAuth());

  final writes = <String>[];
  final _cloud = <String, PlannerRecord>{};
  bool reject = true;
  Future<void> Function(PlannerRecord)? beforeWrite;

  @override
  Future<void> writeRecord(
    User user,
    PlannerRecord record,
    String operation,
  ) async {
    writes.add(record.id);
    await beforeWrite?.call(record);
    if (reject && record.id == 'rejected' && operation == 'create') {
      throw const FirestoreRequestException(403);
    }
    _cloud[record.id] = record;
  }

  @override
  Future<List<PlannerRecord>> read(User user, RecordType type) async =>
      _cloud.values.where((record) => record.type == type).toList();
}

class _QueueTestAuth implements FirebaseAuthService {
  @override
  Future<User> user() async => _QueueTestUser();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _QueueTestUser implements User {
  @override
  String get uid => 'lifeflow-test-user';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

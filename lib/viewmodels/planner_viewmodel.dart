import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/planner_record.dart';
import '../repositories/planner_repository.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';

class PlannerViewModel extends ChangeNotifier {
  PlannerViewModel(this.repository, this.syncService, this.connectivity);
  final PlannerRepository repository;
  final SyncService syncService;
  final ConnectivityService connectivity;
  final _records = <RecordType, List<PlannerRecord>>{};
  StreamSubscription<bool>? _connection;
  Timer? _retry;
  Future<void> _operations = Future<void>.value();

  Future<void> _runInOrder(Future<void> Function() action) {
    final result = _operations.then((_) => action());
    _operations = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  String displayName = '';

  Future<void> setDisplayName(String value) async {
    await repository.database.setDisplayName(value);
    displayName = value;
    notifyListeners();
  }

  bool online = false;
  bool syncing = false;
  int pendingCount = 0;
  String? syncError;
  int _idSequence = 0;

  List<PlannerRecord> records(RecordType type) => _records[type] ?? [];

  Future<void> start() async {
    displayName = await repository.database.displayName();
    online = await connectivity.hasNetwork();
    notifyListeners();
    _connection = connectivity.changes.listen((connected) {
      online = connected;
      notifyListeners();
      if (connected) unawaited(sync());
    });
    _retry = Timer.periodic(const Duration(seconds: 35), (_) {
      if (online && (pendingCount > 0 || syncError != null)) unawaited(sync());
    });
    if (online) {
      await sync();
    } else {
      await _reload();
    }
  }

  Future<void> _reload() async {
    for (final type in RecordType.values) {
      _records[type] = await repository.read(type);
    }
    pendingCount = await repository.pendingCount();
    notifyListeners();
  }

  Future<void> save(
    RecordType type,
    Map<String, dynamic> fields, {
    String? id,
  }) async {
    final record = PlannerRecord(
      id ?? '${DateTime.now().microsecondsSinceEpoch}_${_idSequence++}',
      type,
      fields,
    );
    await _change(record, id == null ? 'create' : 'update');
  }

  Future<void> delete(PlannerRecord record) => _change(record, 'delete');

  Future<void> _change(PlannerRecord record, String operation) =>
      _runInOrder(() async {
        var confirmed = false;
        if (online) {
          try {
            await syncService.saveOnline(record, operation);
            confirmed = true;
          } catch (error) {
            if (!SyncService.canDefer(error)) rethrow;
            syncError =
                'Could not reach Firestore. Saved changes will be retried.';
          }
        }

        if (confirmed) {
          await repository.database.applyConfirmed(record, operation);
          syncError = null;
        } else if (operation == 'delete') {
          await repository.delete(record);
        } else {
          await repository.save(record, creating: operation == 'create');
        }
        await _reload();
      });

  Future<void> sync() {
    if (syncing || !online) return Future<void>.value();
    return _runInOrder(_sync);
  }

  Future<void> _sync() async {
    if (!online) {
      await _reload();
      return;
    }
    syncing = true;
    syncError = null;
    notifyListeners();
    try {
      await syncService.synchronise();
    } on FirebaseAuthException catch (error) {
      syncError = 'Firebase sign-in failed: ${error.code}.';
    } on TimeoutException {
      syncError = 'Firestore timed out. Saved changes will be retried.';
    } on SocketException {
      syncError = 'Cannot reach Firestore. Saved changes will be retried.';
    } catch (error) {
      syncError = error.toString();
    } finally {
      syncing = false;
      await _reload();
    }
  }

  Future<void> reconnect() async {
    online = await connectivity.hasNetwork();
    notifyListeners();
    await sync();
  }

  List<PlannerRecord> agenda(DateTime date) {
    final key = dateKey(date);
    final result = [
      ...records(RecordType.activity).where((item) => item.date == key),
      ...records(RecordType.entertainment).where((item) => item.date == key),
    ];
    result.sort((a, b) => a.text('start').compareTo(b.text('start')));
    return result;
  }

  bool habitScheduled(PlannerRecord habit, DateTime date) {
    if (habit.date.isNotEmpty && dateKey(date).compareTo(habit.date) < 0) {
      return false;
    }
    final frequency = habit.text('frequency');
    if (frequency == 'Weekdays') return date.weekday <= 5;
    if (frequency == 'Monday, Wednesday, Friday') {
      return date.weekday == 1 || date.weekday == 3 || date.weekday == 5;
    }
    if (frequency == 'Weekends') return date.weekday >= 6;
    return true;
  }

  bool habitDone(PlannerRecord habit, DateTime date) =>
      records(RecordType.completion)
          .any((record) => record.id == habitCompletionId(habit.id, date));

  (int, int) habitProgress(DateTime start, int days) {
    var done = 0;
    var scheduled = 0;
    for (var offset = 0; offset < days; offset++) {
      final date = dayAfter(start, offset);
      for (final habit in records(RecordType.habit)) {
        if (!habitScheduled(habit, date)) continue;
        scheduled++;
        if (habitDone(habit, date)) done++;
      }
    }
    return (done, scheduled);
  }

  Future<void> toggleHabit(PlannerRecord habit, DateTime date) async {
    if (!habitScheduled(habit, date)) return;
    final completion = PlannerRecord(
      habitCompletionId(habit.id, date),
      RecordType.completion,
      {'habitId': habit.id, 'date': dateKey(date)},
    );
    if (habitDone(habit, date)) {
      await delete(completion);
    } else {
      await _change(completion, 'create');
    }
  }

  List<PlannerRecord> expensesForWeek(DateTime date) {
    final start = dateKey(weekStart(date));
    final end = dateKey(dayAfter(weekStart(date), 7));
    return records(RecordType.expense)
        .where(
          (record) =>
              record.date.compareTo(start) >= 0 &&
              record.date.compareTo(end) < 0,
        )
        .toList();
  }

  @override
  void dispose() {
    _retry?.cancel();
    _connection?.cancel();
    super.dispose();
  }
}

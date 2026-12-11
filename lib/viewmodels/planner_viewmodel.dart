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
  Future<void>? _activeSync;
  bool _syncAfterSave = false;
  bool _disposed = false;

  Future<T> _runInOrder<T>(Future<T> Function() action) {
    final result = _operations.then((_) => action());
    _operations = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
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
  String? _syncFailure;
  int _rejectedCount = 0;

  String? get syncError =>
      _syncFailure ??
      (_rejectedCount == 0
          ? null
          : 'Firestore rejected $_rejectedCount saved changes. '
                'Local changes are kept. Use Reconnect and sync to try again.');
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
      if (online && (pendingCount > 0 || _syncFailure != null)) {
        unawaited(sync());
      }
    });
    await _runInOrder(_reload);
    if (online) unawaited(sync());
  }

  Future<void> _reload() async {
    for (final type in RecordType.values) {
      _records[type] = await repository.read(type);
    }
    pendingCount = await repository.pendingCount();
    _rejectedCount = await repository.database.pending.rejectedCount(
      repository.database.db,
    );
    if (!_disposed) notifyListeners();
  }

  Future<bool> save(
    RecordType type,
    Map<String, dynamic> fields, {
    String? id,
  }) async {
    final record = PlannerRecord(
      id ?? '${DateTime.now().microsecondsSinceEpoch}_${_idSequence++}',
      type,
      fields,
    );
    return _change(record, id == null ? 'create' : 'update');
  }

  Future<bool> delete(PlannerRecord record) => _change(record, 'delete');

  // Returns true when the change was saved locally and still needs to sync.
  Future<bool> _change(PlannerRecord record, String operation) =>
      _runInOrder(() => _saveChange(record, operation));

  Future<bool> _saveChange(PlannerRecord record, String operation) async {
    if (operation == 'delete') {
      await repository.delete(record);
    } else {
      await repository.save(record, creating: operation == 'create');
    }
    await _reload();

    if (online && !_disposed) {
      _syncAfterSave = true;
      unawaited(sync());
    }
    return true;
  }

  Future<void> sync({bool retryRejected = false}) {
    if (_disposed || !online) return Future<void>.value();
    return _activeSync ??= _runSync(retryRejected: retryRejected);
  }

  Future<void> _runSync({required bool retryRejected}) async {
    try {
      do {
        _syncAfterSave = false;
        await _sync(retryRejected: retryRejected);
        retryRejected = false;
      } while (!_disposed && online && _syncAfterSave);
    } finally {
      _activeSync = null;
    }
  }

  Future<void> _sync({required bool retryRejected}) async {
    syncing = true;
    _syncFailure = null;
    notifyListeners();
    try {
      await syncService.synchronise(retryRejected: retryRejected);
    } on FirebaseAuthException catch (error) {
      _syncFailure = 'Firebase sign-in failed: ${error.code}.';
    } on TimeoutException {
      _syncFailure = 'Firestore timed out. Saved changes will be retried.';
    } on SocketException {
      _syncFailure = 'Cannot reach Firestore. Saved changes will be retried.';
    } catch (error) {
      _syncFailure = error.toString();
    } finally {
      await _runInOrder(() async {
        syncing = false;
        if (!_disposed) await _reload();
      });
    }
  }

  Future<void> reconnect() async {
    online = await connectivity.hasNetwork();
    notifyListeners();
    await sync(retryRejected: true);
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

  Future<bool> toggleHabit(PlannerRecord habit, DateTime date) =>
      _runInOrder(() async {
        if (!habitScheduled(habit, date)) return false;
        final completion = PlannerRecord(
          habitCompletionId(habit.id, date),
          RecordType.completion,
          {'habitId': habit.id, 'date': dateKey(date)},
        );
        return _saveChange(
          completion,
          habitDone(habit, date) ? 'delete' : 'create',
        );
      });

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
    _disposed = true;
    _retry?.cancel();
    _connection?.cancel();
    super.dispose();
  }
}

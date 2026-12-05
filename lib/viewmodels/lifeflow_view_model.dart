import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/planner_record.dart';
import '../services/firestore_service.dart';

class LifeFlowViewModel extends ChangeNotifier {
  LifeFlowViewModel(this.service) {
    for (final kind in RecordKind.values) {
      _subscriptions.add(
        service
            .watch(kind)
            .listen(
              (rows) {
                _records[kind] = rows;
                _readErrors.remove(kind);
                notifyListeners();
              },
              onError: (Object error) {
                _readErrors[kind] =
                    'Could not read ${kind.screenTitle}. Check the connection and database access.';
                notifyListeners();
              },
            ),
      );
    }
  }
  final FirestoreService service;
  final _records = <RecordKind, List<PlannerRecord>>{};
  final _readErrors = <RecordKind, String>{};
  final _subscriptions = <StreamSubscription<List<PlannerRecord>>>[];
  bool _closed = false;
  final messages = StreamController<String>.broadcast();

  List<PlannerRecord> records(RecordKind kind) => _records[kind] ?? const [];
  String? errorFor(RecordKind kind) => _readErrors[kind];
  bool loading(RecordKind kind) =>
      !_records.containsKey(kind) && !_readErrors.containsKey(kind);

  // Firestore updates local listeners immediately. A server acknowledgement can wait until reconnection.
  Future<void> _write(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (error) {
      if (!_closed) {
        messages.add(
          'The change could not be saved. Check database access and try again.',
        );
      }
    }
  }

  void save(PlannerRecord record) =>
      unawaited(_write(() => service.save(record)));
  void delete(PlannerRecord record) =>
      unawaited(_write(() => service.delete(record)));
  void markComplete(PlannerRecord record, bool value) =>
      unawaited(_write(() => service.markComplete(record, value)));
  void markHabit(PlannerRecord record, String day, bool value) =>
      unawaited(_write(() => service.markHabit(record, day, value)));

  List<PlannerRecord> schedule(String day) {
    final rows = [
      ...records(RecordKind.activity),
      ...records(RecordKind.plan),
    ].where((r) => r.date == day).toList();
    rows.sort((a, b) => a.time.compareTo(b.time));
    return rows;
  }

  PlannerRecord? nextPlan(DateTime now) {
    final today = dateKey(now);
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final rows = records(RecordKind.plan)
        .where(
          (r) =>
              !r.completed &&
              (r.date.compareTo(today) > 0 ||
                  (r.date == today &&
                      (r.time.isEmpty || r.time.compareTo(time) >= 0))),
        )
        .toList();
    rows.sort((a, b) => '${a.date}${a.time}'.compareTo('${b.date}${b.time}'));
    return rows.firstOrNull;
  }

  int weekSpending(DateTime now) {
    final monday = dateKey(
      DateTime(now.year, now.month, now.day - now.weekday + 1),
    );
    final today = dateKey(now);
    return records(RecordKind.expense)
        .where(
          (r) => r.date.compareTo(monday) >= 0 && r.date.compareTo(today) <= 0,
        )
        .fold<int>(0, (sum, r) => sum + r.amountCents);
  }

  @override
  void dispose() {
    _closed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    messages.close();
    super.dispose();
  }
}

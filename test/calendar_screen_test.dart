import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/models/activity_model.dart';
import 'package:lifeflow/repositories/activity_repository.dart';
import 'package:lifeflow/services/sync_service.dart';
import 'package:lifeflow/viewmodels/activity_viewmodel.dart';
import 'package:lifeflow/views/calendar/calendar_screen.dart';
import 'package:provider/provider.dart';

class _TestRepository implements ActivityRepository {
  List<Activity> activities = [];

  @override
  Future<List<Activity>> read() async => activities;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestSyncService implements SyncService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Calendar removes an activity when its date changes', (
    tester,
  ) async {
    final repository = _TestRepository();
    final planner = ActivityViewModel(repository, _TestSyncService());
    addTearDown(planner.dispose);
    final today = DateTime.now();

    Activity scheduledFor(DateTime date) {
      return Activity(
        id: 'walk',
        title: 'Evening walk',
        description: '',
        start: DateTime(date.year, date.month, date.day, 17),
        end: DateTime(date.year, date.month, date.day, 18),
        status: 'Pending',
      );
    }

    repository.activities = [scheduledFor(today)];
    await planner.load();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: planner,
        child: const MaterialApp(home: CalendarScreen()),
      ),
    );
    expect(find.text('Evening walk'), findsOneWidget);

    repository.activities = [
      scheduledFor(DateTime(today.year, today.month, today.day + 1)),
    ];
    await planner.load();
    await tester.pump();
    expect(find.text('Evening walk'), findsNothing);
    expect(find.text('No activities scheduled'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:lifeflow/screens/dashboard_screen.dart';
import 'package:lifeflow/screens/record_form_screen.dart';
import 'package:lifeflow/services/firestore_service.dart';
import 'package:lifeflow/viewmodels/lifeflow_view_model.dart';
import 'package:lifeflow/widgets/goal_progress_card.dart';

class MemoryService extends FirestoreService {
  MemoryService() : super('test-user');
  final rows = <RecordKind, List<PlannerRecord>>{};
  PlannerRecord? saved;
  @override
  Stream<List<PlannerRecord>> watch(RecordKind kind) =>
      Stream.value(rows[kind] ?? []);
  @override
  Future<void> save(PlannerRecord record) async {
    saved = record;
  }
}

void main() {
  testWidgets('Open each planner and the Calendar from the Dashboard', (
    tester,
  ) async {
    final vm = LifeFlowViewModel(MemoryService());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: DashboardScreen(dark: false, changeTheme: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final name in [
      ...RecordKind.values.map((kind) => kind.screenTitle),
      'Calendar',
    ]) {
      await tester.scrollUntilVisible(
        find.text(name),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(name));
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(name)),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox());
    vm.dispose();
  });
  test('Expense validation stores positive amounts in cents', () {
    expect(parseAmount(' 100.05 '), 10005);
    for (final invalid in ['0', '-1', '12.555', 'NaN', '', '1e5']) {
      expect(parseAmount(invalid), isNull);
    }
  });
  test(
    'Weekly habit completion respects the Monday boundary across months',
    () {
      const habit = PlannerRecord(
        id: 'h',
        kind: RecordKind.habit,
        title: 'Read',
        habitDays: ['2026-11-29', '2026-11-30', '2026-12-03'],
      );
      expect(habit.weeklyCompletions(DateTime(2026, 12, 4)), 2);
      expect(habit.formFields().containsKey('habitDays'), isFalse);
    },
  );
  test(
    'Calendar, upcoming plan and weekly spending use the same records',
    () async {
      final service = MemoryService();
      const day = '2026-12-05';
      service.rows[RecordKind.activity] = [
        const PlannerRecord(
          id: 'a',
          kind: RecordKind.activity,
          title: 'Walk',
          date: day,
          time: '09:00',
        ),
      ];
      service.rows[RecordKind.plan] = [
        const PlannerRecord(
          id: 'p',
          kind: RecordKind.plan,
          title: 'Film',
          date: day,
          time: '18:00',
        ),
        const PlannerRecord(
          id: 'old',
          kind: RecordKind.plan,
          title: 'Early film',
          date: day,
          time: '08:00',
        ),
      ];
      service.rows[RecordKind.expense] = [
        const PlannerRecord(
          id: 'e',
          kind: RecordKind.expense,
          title: 'Ticket',
          date: day,
          amountCents: 150000,
        ),
        const PlannerRecord(
          id: 'old',
          kind: RecordKind.expense,
          title: 'Last week',
          date: '2026-11-29',
          amountCents: 1000,
        ),
      ];
      final vm = LifeFlowViewModel(service);
      await Future<void>.delayed(Duration.zero);
      expect(vm.schedule(day).map((r) => r.title), [
        'Early film',
        'Walk',
        'Film',
      ]);
      expect(vm.nextPlan(DateTime(2026, 12, 5, 12))?.title, 'Film');
      expect(vm.weekSpending(DateTime(2026, 12, 5)), 150000);
      vm.dispose();
    },
  );
  testWidgets(
    'Expense form rejects zero and passes a valid expense to its service',
    (tester) async {
      final service = MemoryService();
      final vm = LifeFlowViewModel(service);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: vm,
          child: const MaterialApp(home: RecordFormScreen(RecordKind.expense)),
        ),
      );
      await tester.enterText(find.byType(TextFormField).first, 'Cinema');
      await tester.enterText(find.byType(TextFormField).last, '0');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(
        find.text('Enter a positive amount with up to two decimal places.'),
        findsOneWidget,
      );
      expect(service.saved, isNull);
      await tester.enterText(find.byType(TextFormField).last, '1500');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(service.saved?.amountCents, 150000);
      expect(service.saved?.title, 'Cinema');
      vm.dispose();
    },
  );
  testWidgets('Goal card shows numeric and visual progress', (tester) async {
    const goal = PlannerRecord(
      id: 'g',
      kind: RecordKind.goal,
      title: 'Read books',
      target: 4,
      progress: 2,
      unit: 'books',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GoalProgressCard(goal, onTap: () {})),
      ),
    );
    expect(find.text('2 of 4 books'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.5,
    );
  });
}

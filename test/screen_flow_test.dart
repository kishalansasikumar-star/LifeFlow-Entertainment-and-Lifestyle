import 'dart:io';
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:lifeflow/utils/app_colors.dart';
import 'package:lifeflow/utils/app_constants.dart' show dateLabel;
import 'package:intl/intl.dart';
import 'package:lifeflow/utils/app_theme.dart';
import 'package:lifeflow/viewmodels/planner_viewmodel.dart';
import 'package:lifeflow/views/lifeflow_shell.dart';
import 'package:lifeflow/widgets/common/design.dart';
import 'package:lifeflow/widgets/custom/flow_navigation.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Entertainment plans can be added, edited and deleted from the updated screen',
    (tester) async {
      final model = _TestViewModel()..fixtures.clear();
      await _openShell(tester, model);
      await tester.tap(
        find.descendant(
          of: find.byType(FlowNavigation),
          matching: find.text('Entertainment'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'New show');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = find.text('Saved successfully');
      expect(saved, findsOneWidget);
      expect(
        tester.getTopLeft(saved).dy,
        greaterThan(
          tester.getBottomLeft(find.text('Make time for what you love.')).dy,
        ),
      );
      expect(
        tester.getBottomLeft(saved).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const PageStorageKey('entertainment')))
              .dy,
        ),
      );
      expect(find.text('New show'), findsOneWidget);
      final id = model.records(RecordType.entertainment).single.id;

      final edit = find.byTooltip('Edit plan');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Edited show');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Updated successfully'), findsOneWidget);
      expect(saved, findsNothing);
      expect(find.text('Edited show'), findsOneWidget);
      expect(model.records(RecordType.entertainment).single.id, id);

      final delete = find.byTooltip('Delete plan');
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(model.records(RecordType.entertainment), isEmpty);
      expect(find.text('Deleted successfully'), findsOneWidget);
      expect(find.text('Updated successfully'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Deleted successfully'), findsNothing);
      expect(find.text('No upcoming plans.'), findsOneWidget);
    },
  );

  testWidgets(
    'Entertainment completion updates Dashboard and shared Calendar records',
    (tester) async {
      final model = _TestViewModel();
      final plan = model.records(RecordType.entertainment).single;
      final day = dayAfter(DateTime.now(), 1);
      await model.save(RecordType.entertainment, {
        ...plan.toJson(),
        'date': dateKey(day),
      }, id: plan.id);
      await _openShell(tester, model);
      tester.view.physicalSize = const Size(320, 740);
      await tester.pumpAndSettle();

      final dashboard = find.byKey(const PageStorageKey('dashboard'));
      final nav = find.byType(FlowNavigation);
      await tester.tap(
        find.descendant(of: nav, matching: find.text('Entertainment')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), ' GAMING ');
      await tester.pumpAndSettle();
      expect(find.text('No matching upcoming plans.'), findsOneWidget);
      await tester.tap(find.text('Gaming'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      await tester.drag(dashboard, const Offset(0, -540));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('See all'));
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text('Movie night'), findsOneWidget);

      final complete = find.byTooltip('Complete plan');
      await tester.ensureVisible(complete);
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(model.records(RecordType.entertainment).single.completed, isTrue);
      final reopen = find.byTooltip('Mark plan incomplete');
      await tester.ensureVisible(reopen);
      expect(reopen, findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('No upcoming entertainment plans.'), findsOneWidget);

      await tester.drag(dashboard, const Offset(0, -550));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Calendar').last);
      await tester.tap(find.text('Calendar').last);
      await tester.pumpAndSettle();
      if (day.month != DateTime.now().month) {
        await tester.tap(find.byTooltip('Next month'));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == dateLabel(day),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Movie night'), findsOneWidget);
      expect(model.records(RecordType.entertainment).single.id, plan.id);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('See all'));
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(reopen);
      await tester.tap(reopen);
      await tester.pumpAndSettle();
      expect(model.records(RecordType.entertainment).single.completed, isFalse);
    },
  );

  testWidgets('Goal progress validates, completes and reopens the same goal', (
    tester,
  ) async {
    final model = _TestViewModel();
    final goal = model.records(RecordType.goal).single;
    await model.save(RecordType.goal, {
      ...goal.toJson(),
      'date': dateKey(dayAfter(DateTime.now(), -1)),
    }, id: goal.id);
    await model.save(RecordType.goal, {
      'title': 'Study today',
      'current': 0.0,
      'target': 2.0,
      'unit': 'hours',
      'date': dateKey(DateTime.now()),
      'status': 'Active',
    }, id: 'study-goal');

    await _openShell(tester, model);
    tester.view.physicalSize = const Size(320, 740);
    await tester.pumpAndSettle();
    final dashboard = find.ancestor(
      of: find.text('Lifestyle Overview'),
      matching: find.byType(FlowCard),
    );
    await tester.tap(
      find.descendant(of: dashboard, matching: find.text('Personal Goals')),
    );
    await tester.pumpAndSettle();

    final overview = find.ancestor(
      of: find.text('Goals Overview'),
      matching: find.byType(FlowCard),
    );
    expect(
      find.descendant(of: overview, matching: find.text('0%')),
      findsOneWidget,
    );
    final activeCard = find.ancestor(
      of: find.text(goal.title),
      matching: find.byType(FlowCard),
    );
    expect(
      find.descendant(of: activeCard, matching: find.text('Overdue')),
      findsOneWidget,
    );
    expect(find.text('Due today'), findsOneWidget);
    final update = find.descendant(
      of: activeCard,
      matching: find.text('Update progress'),
    );
    await tester.ensureVisible(update);
    await tester.tap(update);
    await tester.pumpAndSettle();
    expect(find.text('Target: 12 books'), findsOneWidget);
    final input = find.byType(TextFormField);
    for (final (value, message) in [
      ('-1', 'Enter zero or more.'),
      ('13', 'Progress cannot exceed the target.'),
    ]) {
      await tester.enterText(input, value);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    }
    await tester.enterText(input, '12');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      model
          .records(RecordType.goal)
          .firstWhere((record) => record.id == goal.id)
          .completed,
      isTrue,
    );
    final goalList = find.byKey(const PageStorageKey('goals'));
    await tester.drag(goalList, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Target achieved'), findsOneWidget);
    expect(find.text('Overdue'), findsNothing);
    final completedCard = find.ancestor(
      of: find.text(goal.title),
      matching: find.byType(FlowCard),
    );
    await tester.tap(
      find.descendant(of: completedCard, matching: find.byTooltip('Edit goal')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Measurement unit'), findsOneWidget);
    expect(find.text('Deadline *'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(3), '6');
    await tester.enterText(find.byType(TextFormField).at(4), 'chapters');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final reopened = model
        .records(RecordType.goal)
        .firstWhere((record) => record.id == goal.id);
    expect(reopened.completed, isFalse);
    expect(reopened.text('unit'), 'chapters');
    expect(reopened.date, dateKey(dayAfter(DateTime.now(), -1)));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('2 active'), findsOneWidget);
  });

  testWidgets('Habit list and count follow the selected date', (tester) async {
    final model = _ScheduledHabitsTestViewModel();
    final previousMonday = dayAfter(weekStart(DateTime.now()), -7);
    await _openShell(tester, model);
    await tester.tap(find.text('Habit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Previous habit week'));
    await tester.pumpAndSettle();

    Future<void> selectDay(DateTime day) async {
      final label = DateFormat('EEEE, d MMMM').format(day);
      final bar = find.bySemanticsLabel(RegExp('^${RegExp.escape(label)},'));
      await tester.ensureVisible(bar);
      await tester.tap(bar);
      await tester.pumpAndSettle();
    }

    await selectDay(previousMonday);
    expect(find.text('1 habit'), findsOneWidget);
    expect(find.text('Read a book'), findsOneWidget);
    expect(find.text('Go for a walk'), findsNothing);

    await selectDay(dayAfter(previousMonday, 1));
    expect(find.text('1 habit'), findsOneWidget);
    expect(find.text('Read a book'), findsNothing);
    expect(find.text('Go for a walk'), findsOneWidget);

    await selectDay(dayAfter(previousMonday, 2));
    expect(find.text('0 habits'), findsOneWidget);
    expect(find.text('No habits scheduled for this day.'), findsOneWidget);
    expect(find.text('Read a book'), findsNothing);
    expect(find.text('Go for a walk'), findsNothing);
  });

  testWidgets(
    'Habit progress excludes future dates and updates with offline completion',
    (tester) async {
      final model = _HabitTestViewModel();
      final today = DateUtils.dateOnly(DateTime.now());
      await _openShell(tester, model);
      tester.view.physicalSize = const Size(320, 740);
      await tester.tap(find.text('Habit'));
      await tester.pumpAndSettle();

      expect(find.text('0 of 1'), findsOneWidget);
      expect(find.text('0% complete'), findsOneWidget);
      expect(find.text('1 habit'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Future date')),
        findsNWidgets(7 - today.weekday),
      );

      final complete = find.byTooltip('Complete habit');
      await tester.drag(
        find.byKey(const PageStorageKey('habits')),
        const Offset(0, -220),
      );
      await tester.pumpAndSettle();
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(find.text('Updated successfully · Sync pending'), findsOneWidget);
      final habitList = find.byKey(const PageStorageKey('habits'));
      await tester.drag(habitList, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1'), findsOneWidget);
      expect(
        find.text('${(100 / today.weekday).round()}% complete'),
        findsOneWidget,
      );

      expect(find.text('Completed today'), findsNothing);
      final nextWeek = find.widgetWithIcon(IconButton, Icons.chevron_right);
      expect(tester.widget<IconButton>(nextWeek).onPressed, isNull);
      await tester.tap(find.byTooltip('Previous habit week'));
      await tester.pumpAndSettle();
      expect(find.text('0% complete'), findsOneWidget);
      expect(find.text('0 of 1'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Future date')), findsNothing);
      expect(tester.widget<IconButton>(nextWeek).onPressed, isNotNull);

      final previousSunday = dayAfter(weekStart(today), -1);
      final sundayLabel = DateFormat('EEEE, d MMMM').format(previousSunday);
      final sunday = find.bySemanticsLabel(
        RegExp('^${RegExp.escape(sundayLabel)},'),
      );
      await tester.ensureVisible(sunday);
      await tester.tap(sunday);
      await tester.pumpAndSettle();
      await tester.drag(habitList, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Habit progress for ${DateFormat('d MMMM yyyy').format(previousSunday)}',
        ),
        findsOneWidget,
      );
      await tester.drag(habitList, const Offset(0, -220));
      await tester.pumpAndSettle();
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(model.completedDates, {dateKey(today), dateKey(previousSunday)});
      await tester.drag(habitList, const Offset(0, 500));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Next habit week'));
      await tester.pumpAndSettle();
      await tester.drag(habitList, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text('Today’s habit progress'), findsOneWidget);
      expect(find.text('1 of 1'), findsOneWidget);
      expect(
        find.text('${(100 / today.weekday).round()}% complete'),
        findsOneWidget,
      );
      expect(tester.widget<IconButton>(nextWeek).onPressed, isNull);
      expect(
        find.bySemanticsLabel(RegExp('Future date')),
        findsNWidgets(7 - today.weekday),
      );
    },
  );

  testWidgets(
    'Entertainment searches plan names within the selected category',
    (tester) async {
      final model = _TestViewModel();
      model.fixtures.add(
        const PlannerRecord('game-search', RecordType.entertainment, {
          'title': 'Game night',
          'category': 'Gaming',
          'status': 'Completed',
          'date': '2026-12-01',
          'start': '18:00',
        }),
      );
      await _openShell(tester, model);
      await tester.tap(
        find.descendant(
          of: find.byType(FlowNavigation),
          matching: find.text('Entertainment'),
        ),
      );
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      final overview = find.ancestor(
        of: find.text('Entertainment Overview'),
        matching: find.byType(FlowCard),
      );
      void checkCounts(int total, int upcoming, int completed) {
        for (final (label, count) in [
          ('Total plans', total),
          ('Upcoming', upcoming),
          ('Completed', completed),
        ]) {
          final tileLabel = find.descendant(
            of: overview,
            matching: find.text(label),
          );
          final tile = find
              .ancestor(of: tileLabel, matching: find.byType(Column))
              .first;
          expect(
            find.descendant(of: tile, matching: find.text('$count')),
            findsOneWidget,
          );
        }
      }

      checkCounts(2, 1, 1);
      await tester.tap(search);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).decoration?.labelText, isNull);
      expect(find.text('Search plans'), findsOneWidget);
      tester.view.resetViewInsets();

      await tester.enterText(search, ' MOVIES ');
      await tester.pumpAndSettle();
      expect(find.text('Movie night'), findsOneWidget);
      expect(find.text('Game night'), findsNothing);
      checkCounts(1, 1, 0);
      await tester.enterText(search, ' NIGHT ');
      await tester.pumpAndSettle();
      expect(find.text('Movie night'), findsOneWidget);
      expect(find.text('Game night'), findsOneWidget);
      checkCounts(2, 1, 1);
      await tester.tap(find.text('Movies').first);
      await tester.pumpAndSettle();
      expect(find.text('Movie night'), findsOneWidget);
      expect(find.text('Game night'), findsNothing);
      checkCounts(1, 1, 0);
      await tester.enterText(search, 'unmatched');
      await tester.pumpAndSettle();
      expect(find.text('No matching upcoming plans.'), findsOneWidget);
      checkCounts(0, 0, 0);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Movie night'), findsOneWidget);
      checkCounts(1, 1, 0);
      await tester.tap(find.text('Gaming'));
      await tester.pumpAndSettle();
      checkCounts(1, 0, 1);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      checkCounts(2, 1, 1);
    },
  );

  testWidgets(
    'Lifestyle overview fits a narrow phone and opens all six destinations',
    (tester) async {
      final model = _TestViewModel();
      final today = DateTime.now();
      for (var index = 0; index < 4; index++) {
        model.fixtures.add(
          PlannerRecord('future-$index', RecordType.entertainment, {
            'title': 'Future game $index',
            'date': dateKey(dayAfter(today, 7)),
            'start': '14:00',
            'category': 'Gaming',
          }),
        );
      }
      await _openShell(tester, model);
      tester.view.physicalSize = const Size(320, 740);
      final expense = model.records(RecordType.expense).single;
      await model.save(RecordType.expense, {
        ...expense.toJson(),
        'amount': 12345678.90,
      }, id: expense.id);
      // Avoid relying on the current hour for the entertainment count.
      final movie = model.records(RecordType.entertainment).first;
      await model.save(RecordType.entertainment, {
        ...movie.toJson(),
        'status': 'Completed',
      }, id: movie.id);
      await tester.pumpAndSettle();

      final overview = find.ancestor(
        of: find.text('Lifestyle Overview'),
        matching: find.byType(FlowCard),
      );
      Finder tileLabel(String label) =>
          find.descendant(of: overview, matching: find.text(label));
      final sizes = <Size>[];
      for (final (label, value, destination) in [
        ('Daily Activities', '0 of 1', 'A little structure, a better day.'),
        ('Daily Habits', '0 of 1', 'Small steps. Lasting change.'),
        ('Entertainment', '4 plans', 'Make time for what you love.'),
        (
          'Weekly Expenses',
          'Rs 12,345,678.90',
          'Spend with a little more intention.',
        ),
        ('Personal Goals', '1 active', 'A clear direction. Your own pace.'),
        ('Weekly Schedule', '2 scheduled', 'Your days, brought together.'),
      ]) {
        tester.view.physicalSize = const Size(320, 740);
        await tester.pumpAndSettle();
        final tile = find
            .ancestor(of: tileLabel(label), matching: find.byType(InkWell))
            .first;
        sizes.add(tester.getSize(tile));
        expect(
          find.descendant(of: tile, matching: find.text(value)),
          findsOneWidget,
        );
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        await tester.tap(tileLabel(label));
        await tester.pumpAndSettle();
        expect(find.text(destination), findsOneWidget);
        if (label == 'Entertainment') {
          await tester.tap(find.text('Movies').first);
          await tester.pumpAndSettle();
          expect(find.text('Future game 0'), findsNothing);
        }
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
      expect(sizes.toSet(), hasLength(1));
      await tester.tap(tileLabel('Entertainment'));
      await tester.pumpAndSettle();
      expect(find.text('Future game 0'), findsOneWidget);
    },
  );

  testWidgets(
    'Planner week, month picker and indicators share the same activities',
    (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      final nextWeek = dayAfter(today, 7);
      final futureDate = DateTime(today.year, today.month + 1, 15);
      final format = DateFormat('d MMMM');
      final monthFormat = DateFormat('MMMM yyyy');
      final model = _TestViewModel();
      await _openShell(tester, model);
      await tester.tap(find.text('Daily Planner'));
      await tester.pumpAndSettle();

      Finder dateCell(DateTime date, String description) =>
          find.bySemanticsLabel(RegExp('^${dateLabel(date)}.*$description'));
      void checkProgress(String count, String percentage, double value) {
        final card = find.ancestor(
          of: find.text('Daily Progress'),
          matching: find.byType(FlowCard),
        );
        expect(
          find.descendant(of: card, matching: find.text(count)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.text(percentage)),
          findsOneWidget,
        );
        final bar = find.descendant(
          of: card,
          matching: find.byType(LinearProgressIndicator),
        );
        expect(tester.widget<LinearProgressIndicator>(bar).value, value);
      }

      checkProgress('0 of 1', '0%', 0);
      expect(dateCell(today, 'Today, Unfinished activities'), findsOneWidget);
      await tester.tap(find.byTooltip('Mark completed'));
      await tester.pumpAndSettle();
      expect(dateCell(today, 'Today, Completed activities'), findsOneWidget);
      expect(find.text('1 of 1 done'), findsOneWidget);
      checkProgress('1 of 1', '100%', 1);

      await tester.drag(
        find.byKey(const ValueKey('planner-week')),
        const Offset(-180, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Activities for ${format.format(nextWeek)}'),
        findsOneWidget,
      );
      expect(find.text('Evening walk'), findsNothing);
      await tester.tap(find.byTooltip('Previous week'));
      await tester.pumpAndSettle();
      expect(
        find.text('Activities for ${format.format(today)}'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Next week'));
      await tester.pumpAndSettle();
      expect(
        find.text('Activities for ${format.format(nextWeek)}'),
        findsOneWidget,
      );
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1 done'), findsOneWidget);

      await tester.tap(find.text(monthFormat.format(today)));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: dateCell(today, 'Today, Completed activities'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(monthFormat.format(futureDate)),
        ),
        findsOneWidget,
      );
      await tester.tap(dateCell(futureDate, r'$'));
      await tester.pumpAndSettle();
      expect(
        find.text('Activities for ${format.format(futureDate)}'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      expect(find.text(dateLabel(futureDate)), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Future activity',
      );
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Future activity'), findsOneWidget);
      checkProgress('0 of 1', '0%', 0);
      expect(dateCell(futureDate, 'Unfinished activities'), findsOneWidget);

      final saved = model
          .records(RecordType.activity)
          .firstWhere((record) => record.title == 'Future activity');
      await model.save(RecordType.activity, {
        ...saved.toJson(),
        'date': dateKey(dayAfter(futureDate, 1)),
      }, id: saved.id);
      await tester.pumpAndSettle();
      expect(find.text('Future activity'), findsNothing);
      final edited = model
          .records(RecordType.activity)
          .firstWhere((record) => record.id == saved.id);
      await model.delete(edited);
      await tester.pumpAndSettle();
      expect(find.text('No activities for this day.'), findsOneWidget);
      checkProgress('0 of 0', '0%', 0);
    },
  );

  testWidgets('Expense card actions are paired at the bottom right', (
    tester,
  ) async {
    await _openShell(tester, _TestViewModel());
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    final edit = find.byTooltip('Edit expense');
    final delete = find.byTooltip('Delete expense');
    await tester.scrollUntilVisible(edit, 150);
    await tester.pumpAndSettle();

    final editBounds = tester.getRect(edit);
    final deleteBounds = tester.getRect(delete);
    expect(editBounds.size, const Size(48, 48));
    expect(deleteBounds.size, editBounds.size);
    expect(deleteBounds.top, closeTo(editBounds.top, 0.01));
    expect(deleteBounds.left - editBounds.right, closeTo(4, 0.01));
    final card = find.ancestor(of: delete, matching: find.byType(FlowCard));
    expect(tester.getRect(card).right - deleteBounds.right, closeTo(13, 0.01));
  });

  testWidgets('Expense period filters chart totals and records together', (
    tester,
  ) async {
    final now = DateTime.now();
    final model = _TestViewModel()..fixtures.clear();
    final lastMonth = DateTime(now.year, now.month, 0);
    for (final (id, date, amount) in [
      ('Today purchase', now, 20),
      ('Last month purchase', lastMonth, 40),
      ('Older purchase', DateTime(now.year, now.month - 3), 80),
    ]) {
      model.fixtures.add(
        PlannerRecord(id, RecordType.expense, {
          'title': id,
          'date': dateKey(date),
          'category': 'Food',
          'amount': amount,
        }),
      );
    }
    await _openShell(tester, model);
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();

    void checkPeriod(String amount, String count) {
      expect(find.text(amount), findsWidgets);
      expect(find.text(count), findsOneWidget);
    }

    Future<void> select(String from, String to) async {
      await tester.tap(find.text(from));
      await tester.pumpAndSettle();
      await tester.tap(find.text(to).last);
      await tester.pumpAndSettle();
    }

    final includesLastMonth =
        dateKey(lastMonth).compareTo(dateKey(weekStart(now))) >= 0;
    checkPeriod(
      includesLastMonth ? 'Rs 60.00' : 'Rs 20.00',
      includesLastMonth ? '2 records' : '1 records',
    );
    await select('This Week', 'Today');
    checkPeriod('Rs 20.00', '1 records');
    expect(find.text('Older purchase'), findsNothing);
    expect(find.text('Last month purchase'), findsNothing);
    await select('Today', 'This Month');
    checkPeriod('Rs 20.00', '1 records');
    await select('This Month', 'Last Month');
    checkPeriod('Rs 40.00', '1 records');
    await select('Last Month', 'All Time');
    checkPeriod('Rs 140.00', '3 records');
    await select('All Time', 'Custom Range');
    expect(find.byType(AlertDialog), findsOneWidget);
    final dates = find.byType(TextFormField);
    final format = DateFormat('dd/MM/yyyy');
    await tester.enterText(dates.first, '31/02/2026');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid date (DD/MM/YYYY).'), findsOneWidget);
    await tester.enterText(dates.first, format.format(dayAfter(now, 1)));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('End date must be on or after the start date.'),
      findsOneWidget,
    );
    await tester.enterText(dates.first, format.format(now));
    await tester.enterText(dates.last, format.format(now));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Custom Range'), findsOneWidget);
    checkPeriod('Rs 20.00', '1 records');
  });

  testWidgets('Weekly spending donut updates when expenses change', (
    tester,
  ) async {
    final model = _TestViewModel()..fixtures.clear();
    await _openShell(tester, model);
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();

    List<PieChartSectionData> segments() =>
        tester.widget<PieChart>(find.byType(PieChart)).data.sections;

    expect(tester.getSize(find.byType(PieChart)), const Size(180, 180));
    expect(segments().single.color, line);
    expect(find.text('Rs 0.00'), findsWidgets);

    Future<void> saveExpense(String id, String category, double amount) async {
      await model.save(RecordType.expense, {
        'title': '$category expense',
        'date': dateKey(DateTime.now()),
        'category': category,
        'amount': amount,
      }, id: id);
      await tester.pumpAndSettle();
    }

    await saveExpense('food', 'Food', 60);
    await saveExpense('hobbies', 'Hobbies', 40);
    expect(segments().map((section) => section.value), [60, 40]);
    expect(segments().first.color, isNot(segments().last.color));
    expect(find.text('Rs 100.00'), findsOneWidget);
    expect(segments().map((section) => section.title), ['60%', '40%']);
    expect(segments().every((section) => section.showTitle), isTrue);
    expect(find.text('60%'), findsNothing);
    expect(find.text('40%'), findsNothing);

    await saveExpense('food', 'Food', 40);
    expect(segments().map((section) => section.value), [40, 40]);
    expect(segments().map((section) => section.title), ['50%', '50%']);

    final food = model
        .records(RecordType.expense)
        .firstWhere((record) => record.id == 'food');
    await model.delete(food);
    await tester.pumpAndSettle();
    expect(segments().single.value, 40);
    expect(segments().single.title, '100%');
  });

  testWidgets(
    'Dashboard shows the nearest three unfinished records of each type',
    (tester) async {
      final now = DateTime.now();
      final tomorrow = dateKey(dayAfter(now, 1));
      final later = dateKey(dayAfter(now, 2));
      final yesterday = dateKey(dayAfter(now, -1));
      final model = _TestViewModel()..fixtures.clear();
      const longName =
          'First scheduled fixture with a generously long title to check ellipsis';
      for (final type in [RecordType.activity, RecordType.entertainment]) {
        for (final (name, date, time, status) in [
          ('Fourth', later, '12:00', 'Pending'),
          ('Third', later, '09:00', 'Pending'),
          ('Finished', tomorrow, '06:00', 'Completed'),
          ('Second', tomorrow, '11:00', 'Pending'),
          ('Past', yesterday, '12:00', 'Pending'),
          (longName, tomorrow, '08:00', 'Pending'),
        ]) {
          model.fixtures.add(
            PlannerRecord(name, type, {
              'title': '${type.name} $name',
              'date': date,
              'start': time,
              'status': status,
              if (type == RecordType.entertainment) 'category': 'Movies',
            }),
          );
        }
      }
      await _openShell(tester, model);

      final dashboard = find.byKey(const PageStorageKey('dashboard'));
      for (final type in ['activity', 'entertainment']) {
        final first = find.text('$type $longName');
        final second = find.text('$type Second');
        final third = find.text('$type Third');
        if (type == 'entertainment') {
          await tester.drag(dashboard, const Offset(0, -620));
          await tester.pumpAndSettle();
        }
        expect(
          tester.getTopLeft(first).dy,
          lessThan(tester.getTopLeft(second).dy),
        );
        expect(
          tester.getTopLeft(second).dy,
          lessThan(tester.getTopLeft(third).dy),
        );
        expect(tester.widget<Text>(first).maxLines, 1);
        expect(tester.widget<Text>(first).overflow, TextOverflow.ellipsis);
        for (final excluded in ['Past', 'Finished', 'Fourth']) {
          expect(find.text('$type $excluded'), findsNothing);
        }
      }

      await tester.ensureVisible(find.text('See all'));
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      expect(find.text('Make time for what you love.'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.drag(dashboard, const Offset(0, 620));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See planner'));
      await tester.pumpAndSettle();
      expect(find.text('A little structure, a better day.'), findsOneWidget);
    },
  );

  testWidgets('Sync status card aligns with the sheet buttons', (tester) async {
    await _openShell(tester, _TestViewModel());
    await tester.tap(find.byTooltip('Connection and sync'));
    await tester.pumpAndSettle();

    final card = find.ancestor(
      of: find.text('All changes are up to date'),
      matching: find.byType(FlowCard),
    );
    final button = find.widgetWithText(FilledButton, 'Done');
    final cardBounds = tester.getRect(card);
    final buttonBounds = tester.getRect(button);
    expect(cardBounds.left, closeTo(buttonBounds.left, 0.01));
    expect(cardBounds.right, closeTo(buttonBounds.right, 0.01));
  });

  testWidgets('Home has no back arrow and other screens return Home', (
    tester,
  ) async {
    await _openShell(tester, _TestViewModel()..fixtures.clear());
    final home = find.byKey(const PageStorageKey('dashboard'));
    final back = find.widgetWithIcon(IconButton, Icons.arrow_back);
    expect(back, findsNothing);

    for (final tab in ['Daily Planner', 'Entertainment', 'Habit', 'Expenses']) {
      await tester.tap(
        find.descendant(
          of: find.byType(FlowNavigation),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(home, findsOneWidget);
    }

    await tester.drag(home, const Offset(0, -420));
    await tester.pumpAndSettle();
    for (final shortcut in ['Personal Goals', 'Calendar']) {
      await tester.ensureVisible(find.text(shortcut).last);
      await tester.tap(find.text(shortcut).last);
      await tester.pumpAndSettle();
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(home, findsOneWidget);
    }
  });

  testWidgets(
    'All seven screens scroll between fixed headers and navigation',
    verifyFixedScrolling,
  );

  testWidgets('All seven screens show centred grey text when empty', (
    tester,
  ) async {
    final model = _TestViewModel()..fixtures.clear();
    await _openShell(tester, model);

    void checkMessage(String message) {
      final text = find.text(message);
      final state = find.ancestor(
        of: text,
        matching: find.byType(EmptyStateText),
      );
      expect(state, findsOneWidget);
      expect(tester.widget<Text>(text).textAlign, TextAlign.center);
      expect(tester.widget<Text>(text).style?.color, muted);
      expect(tester.getCenter(text).dx, closeTo(195, 1));
      expect(
        find.ancestor(of: text, matching: find.byType(FlowCard)),
        findsNothing,
      );
      expect(
        find.descendant(of: state, matching: find.byType(Icon)),
        findsNothing,
      );
    }

    checkMessage('No upcoming activities.');
    checkMessage('No upcoming entertainment plans.');

    for (final (tab, messages, action) in [
      ('Daily Planner', ['No activities for this day.'], 'Add activity'),
      (
        'Entertainment',
        ['No upcoming plans.', 'No completed plans yet.'],
        'Add entertainment plan',
      ),
      ('Habit', ['No habits scheduled for this day.'], 'Add habit'),
      ('Expenses', ['No expenses for this period.'], 'Add expense'),
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byType(FlowNavigation),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      for (final message in messages) {
        checkMessage(message);
      }
      final addButton = find.widgetWithText(FilledButton, action);
      if (addButton.evaluate().isEmpty) {
        await tester.scrollUntilVisible(addButton, 180);
      }
      expect(addButton, findsOneWidget);
    }

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const PageStorageKey('dashboard')),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personal Goals').last);
    await tester.pumpAndSettle();
    checkMessage('No active goals.');
    checkMessage('No completed goals yet.');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    checkMessage('Nothing is planned for this date.');
  });

  testWidgets('Opens seven screens and Calendar uses the same activity', (
    tester,
  ) async {
    final model = _TestViewModel();
    await _openShell(tester, model);

    await _capture(tester, '01-dashboard');
    for (final entry in [
      ('Daily Planner', 'Daily planner', '02-planner'),
      ('Entertainment', 'Entertainment Overview', '04-entertainment'),
      ('Habit', 'Habit tracker', '03-habits'),
      ('Expenses', 'Lifestyle expenses', '05-expenses'),
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byType(FlowNavigation),
          matching: find.text(entry.$1),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
      await _capture(tester, entry.$3);
    }

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const PageStorageKey('dashboard')),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    final goalsCard = find.ancestor(
      of: find.text('Personal Goals').last,
      matching: find.byType(FlowCard),
    );
    final calendarCard = find.ancestor(
      of: find.text('Calendar'),
      matching: find.byType(FlowCard),
    );
    expect(
      find.descendant(of: goalsCard, matching: find.text('67%')),
      findsOneWidget,
    );
    expect(
      tester.getSize(goalsCard).height,
      tester.getSize(calendarCard).height,
    );
    await tester.ensureVisible(find.text('Personal Goals').last);
    await tester.tap(find.text('Personal Goals').last);
    await tester.pumpAndSettle();
    expect(find.text('Active goals'), findsOneWidget);
    await _capture(tester, '06-goals');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Calendar'));
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text("Today's Plan"), findsOneWidget);
    await tester.ensureVisible(find.text('Evening walk'));
    expect(find.text('Evening walk'), findsOneWidget);
    await _capture(tester, '07-calendar');
    await tester.drag(
      find.byKey(const PageStorageKey('calendar')),
      const Offset(0, -460),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Back to today'));
    await tester.tap(find.text('Back to today'));
    await tester.pumpAndSettle();
  });

  testWidgets('Save validates and puts the activity in the planner', (
    tester,
  ) async {
    final model = _TestViewModel();
    await _openShell(tester, model);
    await tester.tap(find.text('Daily Planner'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Activity name *'), findsOneWidget);

    void checkStatusLabels() {
      final sizes = <Size>[];
      for (final status in ['Pending', 'In Progress', 'Completed']) {
        final button = find.widgetWithText(FilledButton, status);
        final label = find.descendant(of: button, matching: find.text(status));
        final text = tester.widget<Text>(label);
        expect(text.style?.fontSize, 12);
        expect(text.style?.fontWeight, FontWeight.w600);
        expect(text.maxLines, 1);
        expect(text.softWrap, isFalse);
        expect(
          tester.getCenter(label).dx,
          closeTo(tester.getCenter(button).dx, 0.01),
        );
        expect(
          tester.getCenter(label).dy,
          closeTo(tester.getCenter(button).dy, 0.01),
        );
        sizes.add(tester.getSize(button));
      }
      expect(sizes.toSet(), hasLength(1));
      expect(sizes.first.height, greaterThanOrEqualTo(48));
    }

    checkStatusLabels();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a value.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Study break');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      model
          .records(RecordType.activity)
          .any((record) => record.title == 'Study break'),
      isTrue,
    );
    final edit = find.byTooltip('Edit activity').first;
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.text('Edit activity'), findsWidgets);
    checkStatusLabels();
  });
}

Future<void> verifyFixedScrolling(
  WidgetTester tester, {
  bool useAndroidViewport = false,
}) async {
  final model = _TestViewModel();
  for (final record in model.fixtures.toList()) {
    for (var index = 0; index < 8; index++) {
      model.fixtures.add(
        PlannerRecord('${record.id}-$index', record.type, record.toJson()),
      );
    }
  }
  await _openShell(tester, model, useAndroidViewport: useAndroidViewport);

  Future<ScrollPosition> checkScroll(String name) async {
    final content = find.byKey(PageStorageKey(name));
    final header = find.byType(ScreenHeading);
    final navigation = find.byType(FlowNavigation);
    final headerBounds = tester.getRect(header);
    final navBounds = tester.getRect(navigation);
    final viewport = tester.getRect(content);
    expect(viewport.top, closeTo(headerBounds.bottom, 0.01));
    expect(viewport.bottom, closeTo(navBounds.top, 0.01));
    expect(headerBounds.top, greaterThanOrEqualTo(useAndroidViewport ? 0 : 26));
    final clip = find.descendant(of: content, matching: find.byType(ClipRect));
    expect(clip, findsWidgets);
    expect(tester.getRect(clip.first), viewport);
    final scrollable = find.descendant(
      of: content,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable.first).position;
    expect(position.pixels, 0);
    expect(position.maxScrollExtent, greaterThan(0));

    for (var step = 0; step < 14 && position.extentAfter > 1; step++) {
      await tester.drag(content, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.getRect(header), headerBounds);
      expect(tester.getRect(navigation), navBounds);
    }
    expect(position.extentAfter, lessThanOrEqualTo(1));
    return position;
  }

  final dashboard = await checkScroll('dashboard');
  for (final (tab, page) in [
    ('Daily Planner', 'planner'),
    ('Entertainment', 'entertainment'),
    ('Habit', 'habits'),
    ('Expenses', 'expenses'),
  ]) {
    await tester.tap(
      find.descendant(
        of: find.byType(FlowNavigation),
        matching: find.text(tab),
      ),
    );
    await tester.pumpAndSettle();
    await checkScroll(page);
  }

  await tester.tap(find.text('Home'));
  await tester.pumpAndSettle();
  expect(dashboard.extentAfter, lessThanOrEqualTo(1));

  await tester.tap(find.text('Personal Goals').last);
  await tester.pumpAndSettle();
  await checkScroll('goals');
  await tester.tap(find.byTooltip('Back'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Calendar'));
  await tester.pumpAndSettle();
  await checkScroll('calendar');
}

Future<void> _openShell(
  WidgetTester tester,
  PlannerViewModel model, {
  bool useAndroidViewport = false,
}) async {
  if (!useAndroidViewport) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 26, bottom: 13);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
  }
  await tester.runAsync(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await font.load();
    if (Platform.environment['LIFEFLOW_CAPTURE'] == '1') {
      final iconBytes = await File(
        '../.lifeflow-tools/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      ).readAsBytes();
      final icons = FontLoader('MaterialIcons')
        ..addFont(Future.value(iconBytes.buffer.asByteData()));
      await icons.load();
    }
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('preview'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: lifeFlowTheme(),
        home: ChangeNotifierProvider.value(
          value: model,
          child: const LifeFlowShell(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  if (Platform.environment['LIFEFLOW_CAPTURE'] != '1') return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('preview')),
    );
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final folder = await Directory('build/previews').create(recursive: true);
    await File('${folder.path}/$name.png')
        .writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

class _TestViewModel extends ChangeNotifier implements PlannerViewModel {
  final sampleDate = dateKey(DateTime.now());
  final fixtures = <PlannerRecord>[];

  _TestViewModel() {
    fixtures.addAll([
      PlannerRecord('walk', RecordType.activity, {
        'title': 'Evening walk',
        'date': sampleDate,
        'start': '17:30',
        'end': '18:00',
        'status': 'Pending',
        'notes': 'A walk in the park.',
      }),
      PlannerRecord('movie', RecordType.entertainment, {
        'title': 'Movie night',
        'date': sampleDate,
        'start': '20:00',
        'status': 'Upcoming',
        'category': 'Movies',
        'notes': 'Pick up popcorn.',
      }),
      PlannerRecord('habit', RecordType.habit, {
        'title': 'Drink water',
        'date': sampleDate,
        'frequency': 'Every day',
        'icon': 0,
        'target': '2 litres',
      }),
      PlannerRecord('expense', RecordType.expense, {
        'title': 'Lunch at Greenhouse',
        'date': sampleDate,
        'category': 'Food',
        'amount': 18.50,
      }),
      PlannerRecord('goal', RecordType.goal, {
        'title': 'Read 12 books',
        'date': sampleDate,
        'unit': 'books',
        'current': 8.0,
        'target': 12.0,
        'status': 'Active',
      }),
    ]);
  }

  @override
  bool get online => true;

  @override
  bool get syncing => false;

  @override
  String? get syncError => null;

  @override
  String get displayName => 'Kisho';

  @override
  int get pendingCount => 0;

  @override
  List<PlannerRecord> records(RecordType type) =>
      fixtures.where((record) => record.type == type).toList();

  @override
  List<PlannerRecord> agenda(DateTime date) => fixtures
      .where(
        (record) =>
            record.date == dateKey(date) &&
            (record.type == RecordType.activity ||
                record.type == RecordType.entertainment),
      )
      .toList();

  @override
  List<PlannerRecord> expensesForWeek(DateTime date) =>
      records(RecordType.expense);

  @override
  (int, int) habitProgress(DateTime start, int days) => (0, days);

  @override
  bool habitDone(PlannerRecord habit, DateTime date) => false;

  @override
  bool habitScheduled(PlannerRecord habit, DateTime date) => true;

  @override
  Future<bool> save(
    RecordType type,
    Map<String, dynamic> fields, {
    String? id,
  }) async {
    fixtures.removeWhere((record) => record.id == id);
    fixtures.add(PlannerRecord(id ?? 'new', type, fields));
    notifyListeners();
    return !online;
  }

  @override
  Future<bool> delete(PlannerRecord record) async {
    fixtures.remove(record);
    notifyListeners();
    return !online;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HabitTestViewModel extends _TestViewModel {
  final completedDates = <String>{};

  @override
  bool get online => false;

  @override
  (int, int) habitProgress(DateTime start, int days) =>
      (completedDates.contains(dateKey(start)) ? 1 : 0, 1);

  @override
  bool habitDone(PlannerRecord habit, DateTime date) =>
      completedDates.contains(dateKey(date));

  @override
  Future<bool> toggleHabit(PlannerRecord habit, DateTime date) async {
    final key = dateKey(date);
    if (!completedDates.remove(key)) {
      completedDates.add(key);
    }
    notifyListeners();
    return !online;
  }
}

class _ScheduledHabitsTestViewModel extends _TestViewModel {
  _ScheduledHabitsTestViewModel() {
    fixtures.removeWhere((record) => record.type == RecordType.habit);
    fixtures.addAll([
      const PlannerRecord('monday', RecordType.habit, {'title': 'Read a book'}),
      const PlannerRecord('tuesday', RecordType.habit, {
        'title': 'Go for a walk',
      }),
    ]);
  }

  @override
  bool habitScheduled(PlannerRecord habit, DateTime date) =>
      habit.id == 'monday'
      ? date.weekday == DateTime.monday
      : date.weekday == DateTime.tuesday;
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class DailyPlannerScreen extends StatefulWidget {
  const DailyPlannerScreen(this.onBack, {super.key});
  final VoidCallback onBack;
  @override
  State<DailyPlannerScreen> createState() => _DailyPlannerScreenState();
}

class _DailyPlannerScreenState extends State<DailyPlannerScreen> {
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  double weekDrag = 0;

  void selectDate(DateTime date) => setState(() => selected = date);

  void moveWeek(int amount) => selectDate(dayAfter(selected, amount * 7));

  Future<void> openMonthPicker(PlannerViewModel model) async {
    final date = await showDialog<DateTime>(
      context: context,
      builder: (_) => ChangeNotifierProvider.value(
        value: model,
        child: _ActivityMonthPicker(selected),
      ),
    );
    if (date != null && mounted) selectDate(date);
  }

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final activities = model
          .agenda(selected)
          .where((record) => record.type == RecordType.activity)
          .toList();
      final done = activities.where((record) => record.completed).length;
      final today = DateUtils.dateOnly(DateTime.now());
      final byDate = _activitiesByDate(model);
      final monday = weekStart(selected);
      void add() =>
          openRecordForm(context, RecordType.activity, date: selected);

      return Column(
        children: [
          ScreenHeading(
            'Daily planner',
            'A little structure, a better day.',
            onBack: widget.onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('planner'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: line,
                        borderRadius: BorderRadius.circular(28),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Previous week',
                              onPressed: () => moveWeek(-1),
                              icon: const Icon(Icons.chevron_left, color: blue),
                            ),
                            Expanded(
                              child: TextButton(
                                onPressed: () => openMonthPicker(model),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                ),
                                child: Text(
                                  DateFormat('MMMM yyyy').format(selected),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Next week',
                              onPressed: () => moveWeek(1),
                              icon: const Icon(
                                Icons.chevron_right,
                                color: blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: () =>
                          selectDate(DateUtils.dateOnly(DateTime.now())),
                      style: TextButton.styleFrom(
                        foregroundColor: navy,
                        backgroundColor: lavender,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text('Today'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  key: const ValueKey('planner-week'),
                  onHorizontalDragStart: (_) => weekDrag = 0,
                  onHorizontalDragUpdate: (details) =>
                      weekDrag += details.delta.dx,
                  onHorizontalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (weekDrag.abs() >= 30) {
                      moveWeek(weekDrag < 0 ? 1 : -1);
                    } else if (velocity.abs() > 120) {
                      moveWeek(velocity < 0 ? 1 : -1);
                    }
                  },
                  child: Row(
                    children: [
                      for (var offset = 0; offset < 7; offset++) ...[
                        if (offset > 0) const SizedBox(width: 4),
                        Expanded(
                          child: _PlannerDate(
                            date: dayAfter(monday, offset),
                            today: today,
                            selected: selected,
                            activities:
                                byDate[dateKey(dayAfter(monday, offset))] ??
                                const [],
                            onSelect: selectDate,
                            showWeekday: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DailyProgressCard(done, activities.length),
                const SizedBox(height: 16),
                SectionHeading(
                  'Activities for ${DateFormat('d MMMM').format(selected)}',
                  '$done of ${activities.length} done',
                ),
                if (activities.isEmpty)
                  const EmptyStateText('No activities for this day.'),
                for (final activity in activities) ...[
                  _ActivityCard(activity),
                  const SizedBox(height: 15),
                ],
                const SizedBox(height: 14),
                FlowButton('Add activity', add),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _DailyProgressCard extends StatelessWidget {
  const _DailyProgressCard(this.completed, this.total);

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) => FlowCard(
    gradient: flowGradient,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Progress',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                '$completed of $total',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              percent(completed, total),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const Text(
          'Activities completed',
          style: TextStyle(color: lavender, fontSize: 13),
        ),
        const SizedBox(height: 7),
        FlowProgress(
          fraction(completed, total),
          color: const Color(0xFFBEBEFF),
        ),
      ],
    ),
  );
}

Map<String, List<PlannerRecord>> _activitiesByDate(PlannerViewModel model) {
  final days = <String, List<PlannerRecord>>{};
  for (final activity in model.records(RecordType.activity)) {
    days.putIfAbsent(activity.date, () => []).add(activity);
  }
  return days;
}

class _PlannerDate extends StatelessWidget {
  const _PlannerDate({
    required this.date,
    required this.today,
    required this.selected,
    required this.activities,
    required this.onSelect,
    this.showWeekday = false,
    this.inMonth = true,
  });

  final DateTime date;
  final DateTime today;
  final DateTime selected;
  final List<PlannerRecord> activities;
  final ValueChanged<DateTime> onSelect;
  final bool showWeekday;
  final bool inMonth;

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(date, today);
    final isSelected = DateUtils.isSameDay(date, selected);
    final hasPending = activities.any((record) => !record.completed);
    final hasCompleted = activities.any((record) => record.completed);

    return Semantics(
      label: [
        dateLabel(date),
        if (isToday) 'Today',
        if (hasPending) 'Unfinished activities',
        if (hasCompleted) 'Completed activities',
      ].join(', '),
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      onTap: () => onSelect(date),
      child: InkWell(
        onTap: () => onSelect(date),
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFBEBEFF)
                : showWeekday
                ? const Color(0xFFF5F5F5)
                : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isToday ? blue : Colors.transparent),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: showWeekday ? 62 : 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (showWeekday) ...[
                    Text(
                      DateFormat('E').format(date)[0],
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: inMonth ? ink : muted,
                      fontSize: 16,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 9,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (hasPending)
                          const Icon(Icons.circle, color: navy, size: 5),
                        if (hasPending && hasCompleted)
                          const SizedBox(width: 3),
                        if (hasCompleted)
                          const Icon(Icons.check, color: blue, size: 9),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityMonthPicker extends StatefulWidget {
  const _ActivityMonthPicker(this.selected);
  final DateTime selected;

  @override
  State<_ActivityMonthPicker> createState() => _ActivityMonthPickerState();
}

class _ActivityMonthPickerState extends State<_ActivityMonthPicker> {
  late DateTime month = DateTime(widget.selected.year, widget.selected.month);

  void moveMonth(int offset) =>
      setState(() => month = DateTime(month.year, month.month + offset));

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final today = DateUtils.dateOnly(DateTime.now());
      final first = weekStart(month);
      final last = DateTime(month.year, month.month + 1, 0);
      final rows = ((month.weekday - 1 + last.day) / 7).ceil();
      final byDate = _activitiesByDate(model);
      return Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => moveMonth(-1),
                    icon: const Icon(Icons.chevron_left, color: blue),
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy').format(month),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: () => moveMonth(1),
                    icon: const Icon(Icons.chevron_right, color: blue),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final letter in 'MTWTFSS'.split(''))
                    Expanded(
                      child: Text(
                        letter,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              for (var row = 0; row < rows; row++)
                Row(
                  children: [
                    for (var column = 0; column < 7; column++)
                      Expanded(
                        child: _date(
                          dayAfter(first, row * 7 + column),
                          today,
                          byDate,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 6),
              const Wrap(
                spacing: 16,
                children: [
                  Text(
                    '●  Unfinished',
                    style: TextStyle(color: navy, fontSize: 12),
                  ),
                  Text(
                    '✓  Completed',
                    style: TextStyle(color: blue, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _date(
    DateTime date,
    DateTime today,
    Map<String, List<PlannerRecord>> byDate,
  ) => _PlannerDate(
    date: date,
    today: today,
    selected: widget.selected,
    activities: byDate[dateKey(date)] ?? const [],
    onSelect: (date) => Navigator.pop(context, date),
    inMonth: date.month == month.month,
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard(this.activity);
  final PlannerRecord activity;

  Future<void> toggle(BuildContext context) async {
    final model = Provider.of<PlannerViewModel>(context, listen: false);
    try {
      await model.save(RecordType.activity, {
        ...activity.toJson(),
        'status': activity.completed ? 'Pending' : 'Completed',
      }, id: activity.id);
      if (context.mounted)
        showFeedback(
          context,
          model.online
              ? 'Activity updated.'
              : 'Saved on this device. Sync pending.',
        );
    } catch (_) {
      if (context.mounted)
        showFeedback(context, 'Could not update the activity.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => FlowCard(
    padding: const EdgeInsets.fromLTRB(16, 6, 8, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: flowTitle(activity.title)),
            SizedBox.square(
              dimension: 48,
              child: IconButton(
                tooltip: activity.completed ? 'Mark pending' : 'Mark completed',
                color: activity.completed ? blue : muted,
                icon: Icon(
                  activity.completed
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked,
                ),
                onPressed: () => toggle(context),
              ),
            ),
          ],
        ),
        if (activity.text('notes').isNotEmpty)
          smallText(activity.text('notes')),
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      timeRange(activity),
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    StatusBadge(activity.text('status')),
                  ],
                ),
              ),
            ),
            RecordActions(activity, 'activity'),
          ],
        ),
      ],
    ),
  );
}

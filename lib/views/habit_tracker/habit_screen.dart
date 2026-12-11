import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class HabitScreen extends StatefulWidget {
  const HabitScreen(this.onBack, {super.key});
  final VoidCallback onBack;

  @override
  State<HabitScreen> createState() => _HabitScreenState();
}

class _HabitScreenState extends State<HabitScreen> {
  DateTime? selectedDate;

  void changeWeek(DateTime date, DateTime today, int direction) {
    final nextDate = dayAfter(date, direction * 7);
    setState(() => selectedDate = nextDate.isAfter(today) ? today : nextDate);
  }

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final today = DateUtils.dateOnly(DateTime.now());
      final date = selectedDate ?? today;
      final habits = model
          .records(RecordType.habit)
          .where((habit) => model.habitScheduled(habit, date))
          .toList();
      final isToday = DateUtils.isSameDay(date, today);
      final daily = model.habitProgress(date, 1);
      final week = weekStart(date);
      final days = [
        for (var index = 0; index < 7; index++) dayAfter(week, index),
      ];
      final progress = [
        for (final day in days)
          day.isAfter(today) ? (0, 0) : model.habitProgress(day, 1),
      ];
      final weeklyDone = progress.fold(0, (sum, day) => sum + day.$1);
      final weeklyScheduled = progress.fold(0, (sum, day) => sum + day.$2);
      void add() => openRecordForm(context, RecordType.habit);
      return Column(
        children: [
          ScreenHeading(
            'Habit tracker',
            'Small steps. Lasting change.',
            onBack: widget.onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('habits'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                _DayProgress(
                  isToday
                      ? 'Today’s habit progress'
                      : 'Habit progress for ${DateFormat('d MMMM yyyy').format(date)}',
                  daily,
                ),
                const SizedBox(height: 16),
                SectionHeading(
                  'Weekly progress',
                  '${percent(weeklyDone, weeklyScheduled)} complete',
                ),
                Material(
                  color: lavender,
                  borderRadius: BorderRadius.circular(10),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous habit week',
                        icon: const Icon(Icons.chevron_left, color: navy),
                        onPressed: () => changeWeek(date, today, -1),
                      ),
                      Expanded(
                        child: Text(
                          '${DateFormat('d MMM').format(week)} – ${DateFormat('d MMM yyyy').format(days.last)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: navy,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next habit week',
                        icon: const Icon(Icons.chevron_right),
                        color: navy,
                        onPressed: week.isBefore(weekStart(today))
                            ? () => changeWeek(date, today, 1)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var index = 0; index < days.length; index++)
                      Expanded(
                        child: _WeekBar(
                          days[index],
                          today,
                          progress[index],
                          selected: DateUtils.isSameDay(days[index], date),
                          onSelect: days[index].isAfter(today)
                              ? null
                              : () =>
                                    setState(() => selectedDate = days[index]),
                        ),
                      ),
                  ],
                ),
                const Divider(height: 30, color: line),
                SectionHeading(
                  'Your habits',
                  habits.length == 1 ? '1 habit' : '${habits.length} habits',
                ),
                if (habits.isEmpty)
                  const EmptyStateText('No habits scheduled for this day.'),
                for (final habit in habits) ...[
                  _HabitCard(habit, date),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),
                FlowButton('Add habit', add),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _DayProgress extends StatelessWidget {
  const _DayProgress(this.heading, this.progress);
  final String heading;
  final (int, int) progress;

  @override
  Widget build(BuildContext context) => FlowCard(
    gradient: flowGradient,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                heading,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.check_circle_outline, color: lavender, size: 17),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '${progress.$1} of ${progress.$2}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              percent(progress.$1, progress.$2),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const Text(
          'Habits completed',
          style: TextStyle(color: lavender, fontSize: 12),
        ),
        const SizedBox(height: 7),
        FlowProgress(
          fraction(progress.$1, progress.$2),
          color: const Color(0xFFBEBEFF),
        ),
        const Divider(height: 18, color: Colors.white24),
        Row(
          children: [
            Expanded(child: _count(progress.$1, 'Completed')),
            Expanded(child: _count(progress.$2 - progress.$1, 'Remaining')),
          ],
        ),
      ],
    ),
  );

  Widget _count(int value, String label) => Column(
    children: [
      Text(
        '$value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(label, style: const TextStyle(color: lavender, fontSize: 11)),
    ],
  );
}

class _WeekBar extends StatelessWidget {
  const _WeekBar(
    this.day,
    this.today,
    this.progress, {
    required this.selected,
    required this.onSelect,
  });
  final DateTime day;
  final DateTime today;
  final (int, int) progress;
  final bool selected;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    final value = fraction(progress.$1, progress.$2);
    final label = progress.$2 == 0 ? '—' : percent(progress.$1, progress.$2);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: onSelect != null,
      onTap: onSelect,
      label:
          '${DateFormat('EEEE, d MMMM').format(day)}, ${day.isAfter(today)
              ? 'Future date'
              : progress.$2 == 0
              ? 'No scheduled habits'
              : '${progress.$1} of ${progress.$2} completed, $label'}',
      excludeSemantics: true,
      child: Material(
        color: selected ? lavender : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
            child: Column(
              children: [
                SizedBox(
                  height: 19,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: const TextStyle(color: navy, fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      height: 84,
                      width: 23,
                      color: selected ? tinted : lavender,
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        widthFactor: 1,
                        heightFactor: value,
                        child: const ColoredBox(color: navy),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  DateFormat('E').format(day)[0],
                  style: TextStyle(
                    color: selected ? navy : muted,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard(this.habit, this.date);
  final PlannerRecord habit;
  final DateTime date;

  Future<void> toggle(BuildContext context, PlannerViewModel model) async {
    final feedback = context.read<FeedbackController>();
    try {
      final pendingSync = await model.toggleHabit(habit, date);
      feedback.show(FeedbackKind.updated, pendingSync: pendingSync);
    } catch (_) {
      feedback.show(FeedbackKind.error, text: updateFailedMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = Provider.of<PlannerViewModel>(context, listen: false);
    final done = model.habitDone(habit, date);
    final scheduled = model.habitScheduled(habit, date);
    return FlowCard(
      padding: const EdgeInsets.fromLTRB(12, 2, 8, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: lavender,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(recordIcon(habit), color: navy, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    flowTitle(habit.title),
                    smallText(
                      '${habit.text('target')} · ${habit.text('frequency')}',
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: done ? 'Undo completion' : 'Complete habit',
                color: blue,
                onPressed: scheduled ? () => toggle(context, model) : null,
                icon: Icon(
                  done
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked,
                ),
              ),
            ],
          ),

          Row(
            children: [
              Expanded(
                child: done
                    ? const SizedBox.shrink()
                    : Text(
                        scheduled
                            ? 'Ready when you are'
                            : DateUtils.isSameDay(date, DateTime.now())
                            ? 'Not scheduled today'
                            : 'Not scheduled for this day',
                        style: const TextStyle(color: navy, fontSize: 12),
                      ),
              ),
              RecordActions(habit, 'habit'),
            ],
          ),
        ],
      ),
    );
  }
}

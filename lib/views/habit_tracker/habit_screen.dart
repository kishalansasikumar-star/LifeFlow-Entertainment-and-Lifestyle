import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class HabitScreen extends StatelessWidget {
  const HabitScreen(this.onBack, {super.key});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final today = DateTime.now();
      final habits = model.records(RecordType.habit);
      final daily = model.habitProgress(today, 1);
      final week = weekStart(today);
      final weekly = model.habitProgress(week, 7);
      void add() => openRecordForm(context, RecordType.habit);
      return Column(
        children: [
          ScreenHeading(
            'Habit tracker',
            'Small steps. Lasting change.',
            onBack: onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('habits'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                FlowCard(
                  gradient: flowGradient,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TODAY’S MOMENTUM',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${daily.$1} / ${daily.$2}',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'Today',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'habits completed',
                        style: TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      FlowProgress(fraction(daily.$1, daily.$2)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FlowCard(
                  child: Column(
                    children: [
                      SectionHeading(
                        'This week',
                        '${percent(weekly.$1, weekly.$2)} complete',
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var index = 0; index < 7; index++)
                            _WeekBar(
                              'MTWTFSS'[index],
                              model.habitProgress(dayAfter(week, index), 1),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeading('Your habits', 'Daily routine'),
                if (habits.isEmpty)
                  const EmptyStateText('No habits yet. Add a habit to start.'),
                for (final habit in habits) ...[
                  _HabitCard(habit, today),
                  const SizedBox(height: 15),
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

class _WeekBar extends StatelessWidget {
  const _WeekBar(this.day, this.progress);
  final String day;
  final (int, int) progress;
  @override
  Widget build(BuildContext context) {
    final value = fraction(progress.$1, progress.$2);
    return Semantics(
      label: '$day, ${progress.$1} of ${progress.$2} completed',
      child: SizedBox(
        width: 36,
        child: Column(
          children: [
            Container(
              height: 48,
              width: 20,
              color: lavender,
              alignment: Alignment.bottomCenter,
              child: Container(height: 48 * value, color: blue),
            ),
            const SizedBox(height: 6),
            Text(day, style: const TextStyle(color: muted, fontSize: 12)),
          ],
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
    try {
      await model.toggleHabit(habit, date);
      if (context.mounted)
        showFeedback(
          context,
          model.online
              ? 'Habit updated.'
              : 'Saved on this device. Sync pending.',
        );
    } catch (_) {
      if (context.mounted)
        showFeedback(context, 'Could not update the habit.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = Provider.of<PlannerViewModel>(context, listen: false);
    final done = model.habitDone(habit, date);
    final scheduled = model.habitScheduled(habit, date);
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(recordIcon(habit), color: blue),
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
                child: Text(
                  done
                      ? 'Completed today'
                      : scheduled
                      ? 'Ready when you are'
                      : 'Not scheduled today',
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

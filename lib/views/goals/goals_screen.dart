import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen(this.onBack, {super.key});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final goals = model.records(RecordType.goal);
      final active = goals.where((goal) => !goal.completed).toList();
      final completed = goals.where((goal) => goal.completed).toList();
      void add() => openRecordForm(context, RecordType.goal);
      return Column(
        children: [
          ScreenHeading(
            'Personal goals',
            'A clear direction. Your own pace.',
            onAdd: add,
            onBack: onBack,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('goals'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                FlowCard(
                  color: lavender,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.track_changes, color: blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: flowTitle('Progress, not perfection.'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      smallText(
                        '${active.length} active goals · ${completed.length} milestones reached',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeading('Active goals', '${active.length} goals'),
                if (active.isEmpty) const EmptyStateText('No active goals.'),
                for (final goal in active) ...[
                  _GoalCard(goal),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 6),
                SectionHeading('Completed', '${completed.length} goals'),
                if (completed.isEmpty)
                  const EmptyStateText('No completed goals yet.'),
                for (final goal in completed) ...[
                  _GoalCard(goal),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 12),
                FlowButton('Add personal goal', add),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.goal);
  final PlannerRecord goal;

  String amount(double value) {
    final unit = goal.text('unit');
    final formatted = compactNumber(value);
    if (unit.toLowerCase() == 'rs') return 'Rs $formatted';
    return '$formatted $unit'.trim();
  }

  @override
  Widget build(BuildContext context) {
    final current = goal.number('current');
    final target = goal.number('target');
    final deadline = DateTime.tryParse(goal.date);
    final reached = DateTime.tryParse(goal.text('reached'));
    return FlowCard(
      onTap: goal.completed
          ? () => openRecordForm(context, RecordType.goal, record: goal)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                goal.completed
                    ? Icons.check_circle_outline
                    : Icons.track_changes,
                color: blue,
              ),
              const SizedBox(width: 8),
              Expanded(child: flowTitle(goal.title)),
              if (goal.completed)
                IconButton(
                  tooltip: 'Delete goal',
                  icon: const Icon(Icons.delete_outline, color: danger),
                  onPressed: () => confirmRecordDelete(context, goal),
                ),
            ],
          ),
          const SizedBox(height: 9),
          if (!goal.completed && goal.text('notes').isNotEmpty) ...[
            smallText(goal.text('notes')),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  '${amount(current)} / ${amount(target)}',
                  style: const TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                percent(current, target),
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FlowProgress(fraction(current, target)),
          if (!goal.completed)
            Row(
              children: [
                Expanded(
                  child: Text(
                    deadline == null ? '' : 'Due ${dateLabel(deadline)}',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ),
                RecordActions(goal, 'goal'),
              ],
            )
          else if (reached != null) ...[
            const SizedBox(height: 6),
            Text(
              'Reached ${dateLabel(reached)}',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

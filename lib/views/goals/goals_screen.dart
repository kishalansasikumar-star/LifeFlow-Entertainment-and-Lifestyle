import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../utils/validators.dart';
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
                _GoalsOverview(goals.length, active.length, completed.length),
                const SizedBox(height: 16),
                SectionHeading('Active goals', _goalCount(active.length)),
                if (active.isEmpty) const EmptyStateText('No active goals.'),
                for (final goal in active) ...[
                  _GoalCard(goal),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 6),
                SectionHeading('Completed goals', _goalCount(completed.length)),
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

String _goalCount(int count) => count == 1 ? '1 goal' : '$count goals';

String _goalAmount(double value, String unit) {
  final amount = compactNumber(value);
  if (unit.toLowerCase() == 'rs') return 'Rs $amount';
  return '$amount $unit'.trim();
}

class _GoalsOverview extends StatelessWidget {
  const _GoalsOverview(this.total, this.active, this.completed);
  final int total;
  final int active;
  final int completed;

  @override
  Widget build(BuildContext context) => FlowCard(
    gradient: flowGradient,
    padding: const EdgeInsets.all(12),
    child: Column(
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Goals Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.track_changes, color: lavender, size: 17),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(child: _total('Total goals', total)),
            const SizedBox(width: 6),
            Expanded(child: _total('Active', active)),
            const SizedBox(width: 6),
            Expanded(child: _total('Completed', completed)),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Goal completion rate',
                style: TextStyle(color: lavender, fontSize: 12),
              ),
            ),
            Text(
              percent(completed, total),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        FlowProgress(
          fraction(completed, total),
          color: const Color(0xFFBEBEFF),
        ),
      ],
    ),
  );

  Widget _total(String label, int count) => Container(
    height: 54,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(
          height: 15,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(color: lavender, fontSize: 11),
            ),
          ),
        ),
      ],
    ),
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.goal);
  final PlannerRecord goal;

  void _updateProgress(BuildContext context) {
    final model = context.read<PlannerViewModel>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => _GoalProgressSheet(goal, model),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = goal.number('current');
    final target = goal.number('target');
    final unit = goal.text('unit');
    final deadline = DateTime.tryParse(goal.date);
    final today = DateUtils.dateOnly(DateTime.now());
    final dueToday = DateUtils.isSameDay(deadline, today);
    final overdue =
        !goal.completed && deadline != null && deadline.isBefore(today);
    final reached = DateTime.tryParse(goal.text('reached'));
    const achieved = Color(0xFF087D44);
    void edit() => openRecordForm(context, RecordType.goal, record: goal);
    return FlowCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      onTap: goal.completed ? edit : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                goal.completed
                    ? Icons.check_circle_outline
                    : Icons.track_changes,
                color: goal.completed ? achieved : navy,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(child: flowTitle(goal.title)),
              if (goal.completed)
                const Text(
                  '100%',
                  style: TextStyle(
                    color: achieved,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (goal.text('notes').isNotEmpty) ...[
            const SizedBox(height: 5),
            smallText(goal.text('notes')),
          ],
          const SizedBox(height: 8),
          if (goal.completed)
            const Text(
              'Target achieved',
              style: TextStyle(color: achieved, fontWeight: FontWeight.w600),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${compactNumber(current)} of ${_goalAmount(target, unit)}',
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  percent(current, target),
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          if (!goal.completed) ...[
            const SizedBox(height: 7),
            FlowProgress(fraction(current, target)),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (deadline != null)
                      Text(
                        dueToday ? 'Due today' : 'Due ${dateLabel(deadline)}',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    if (goal.completed) ...[
                      Text(
                        _goalAmount(target, unit),
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                      if (reached != null)
                        Text(
                          'Reached ${dateLabel(reached)}',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                    ],
                    if (overdue)
                      const Text(
                        'Overdue',
                        style: TextStyle(
                          color: danger,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              RecordActions(goal, 'goal'),
            ],
          ),
          if (!goal.completed)
            FlowButton(
              'Update progress',
              () => _updateProgress(context),
              secondary: true,
            ),
        ],
      ),
    );
  }
}

class _GoalProgressSheet extends StatefulWidget {
  const _GoalProgressSheet(this.goal, this.model);
  final PlannerRecord goal;
  final PlannerViewModel model;

  @override
  State<_GoalProgressSheet> createState() => _GoalProgressSheetState();
}

class _GoalProgressSheetState extends State<_GoalProgressSheet> {
  final formKey = GlobalKey<FormState>();
  late final progress = TextEditingController(
    text: widget.goal.number('current').toString(),
  );
  bool saving = false;
  String? saveError;

  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !formKey.currentState!.validate()) return;
    final goal = widget.goal;
    final target = goal.number('target');
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      saving = true;
      saveError = null;
    });
    try {
      await widget.model.save(RecordType.goal, {
        ...goal.toJson(),
        ...goalProgressFields(double.parse(progress.text.trim()), target, goal),
      }, id: goal.id);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.model.online
                ? 'Progress saved.'
                : 'Saved on this device. Sync pending.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        saveError = 'Could not save progress. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final target = goal.number('target');
    final unit = goal.text('unit');
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Update progress',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                flowTitle(goal.title),
                const SizedBox(height: 4),
                smallText(
                  'Current: ${_goalAmount(goal.number('current'), unit)}',
                ),
                smallText('Target: ${_goalAmount(target, unit)}'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: progress,
                  enabled: !saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: unit.isEmpty
                        ? 'Current progress'
                        : 'Current progress ($unit)',
                  ),
                  validator: (value) {
                    final error = validNumber(value, allowZero: true);
                    if (error != null) return error;
                    if (double.parse(value!.trim()) > target) {
                      return 'Progress cannot exceed the target.';
                    }
                    return null;
                  },
                ),
                if (saveError != null)
                  Text(saveError!, style: const TextStyle(color: danger)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FlowButton(
                        'Cancel',
                        saving ? null : () => Navigator.pop(context),
                        secondary: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FlowButton(
                        saving ? 'Saving…' : 'Save',
                        saving ? null : save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

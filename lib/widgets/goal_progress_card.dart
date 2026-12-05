import 'package:flutter/material.dart';

import '../models/planner_record.dart';

class GoalProgressCard extends StatelessWidget {
  const GoalProgressCard(
    this.goal, {
    super.key,
    required this.onTap,
    this.onDelete,
  });
  final PlannerRecord goal;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context) {
    final value = goal.target > 0
        ? (goal.progress / goal.target).clamp(0.0, 1.0)
        : 0.0;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: 'Delete goal',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: onDelete,
                    ),
                ],
              ),
              Text('${goal.progress} of ${goal.target} ${goal.unit}'),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: value,
                minHeight: 7,
                color: const Color(0xffa56de2),
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 8),
              Text('Due ${goal.date}'),
            ],
          ),
        ),
      ),
    );
  }
}

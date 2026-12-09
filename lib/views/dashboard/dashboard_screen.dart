// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.openTab,
    required this.openEntertainment,
    required this.openGoals,
    required this.openCalendar,
    required this.openSync,
  });
  final ValueChanged<int> openTab;
  final VoidCallback openEntertainment;
  final VoidCallback openGoals;
  final VoidCallback openCalendar;
  final VoidCallback openSync;

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final today = DateTime.now();
      final activityRecords = model.records(RecordType.activity);
      final entertainmentRecords = model.records(RecordType.entertainment);
      final greeting = today.hour < 12
          ? 'Good morning'
          : (today.hour < 18 ? 'Good afternoon' : 'Good evening');
      final activities = model
          .agenda(today)
          .where((item) => item.type == RecordType.activity)
          .toList();
      final done = activities.where((activity) => activity.completed).length;
      final upcomingActivities = _upcoming(activityRecords, today);
      final upcomingPlans = _upcoming(entertainmentRecords, today);
      final weekly = model.expensesForWeek(today);
      final spending = weekly.fold<double>(
        0,
        (sum, expense) => sum + expense.number('amount'),
      );
      final week = weekStart(today);
      final firstDay = dateKey(week);
      final endOfWeek = dateKey(dayAfter(week, 7));
      final scheduled = [...activityRecords, ...entertainmentRecords]
          .where(
            (record) =>
                record.date.compareTo(firstDay) >= 0 &&
                record.date.compareTo(endOfWeek) < 0,
          )
          .length;
      final habit = model.habitProgress(today, 1);
      final goals = model.records(RecordType.goal);
      final activeGoals = goals.where((goal) => !goal.completed).toList();

      return Column(
        children: [
          ScreenHeading(
            model.displayName.isEmpty
                ? greeting
                : '$greeting, ${model.displayName}',
            dateLabel(today),
            trailing: IconButton(
              tooltip: 'Connection and sync',
              onPressed: openSync,
              color: blue,
              icon: Icon(
                !model.online
                    ? Icons.cloud_off_outlined
                    : (model.syncError != null
                          ? Icons.cloud_queue
                          : Icons.cloud_done_outlined),
              ),
            ),
            onTitleTap: () => _editName(context, model),
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('dashboard'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                if (!model.online ||
                    model.syncError != null ||
                    model.syncing) ...[
                  InkWell(
                    onTap: openSync,
                    child: Text(
                      !model.online
                          ? 'Offline · Changes stay on this device'
                          : model.syncing
                          ? 'Synchronising…'
                          : 'Sync needs attention',
                      style: const TextStyle(color: navy, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                _LifestyleOverview([
                  _OverviewTile(
                    Icons.event_available_outlined,
                    'Daily Activities',
                    '$done of ${activities.length}',
                    () => openTab(1),
                  ),
                  _OverviewTile(
                    Icons.check_circle_outline,
                    'Daily Habits',
                    '${habit.$1} of ${habit.$2}',
                    () => openTab(3),
                  ),
                  _OverviewTile(
                    Icons.movie_creation_outlined,
                    'Entertainment',
                    '${upcomingPlans.length} plans',
                    openEntertainment,
                  ),
                  _OverviewTile(
                    Icons.account_balance_wallet_outlined,
                    'Weekly Expenses',
                    money(spending),
                    () => openTab(4),
                  ),
                  _OverviewTile(
                    Icons.track_changes,
                    'Personal Goals',
                    '${activeGoals.length} active',
                    openGoals,
                  ),
                  _OverviewTile(
                    Icons.calendar_today_outlined,
                    'Weekly Schedule',
                    '$scheduled scheduled',
                    openCalendar,
                  ),
                ]),
                const SizedBox(height: 24),
                SectionHeading(
                  'Upcoming Activities',
                  'See planner',
                  onTap: () => openTab(1),
                ),
                if (upcomingActivities.isEmpty)
                  const EmptyStateText('No upcoming activities.')
                else
                  for (final (index, activity)
                      in upcomingActivities.take(3).indexed) ...[
                    if (index > 0) const SizedBox(height: 8),
                    _Preview(
                      Icons.access_time,
                      activity.title,
                      [
                        shortDate(activity),
                        timeRange(activity),
                        activity.text('notes'),
                      ].where((value) => value.isNotEmpty).join(' · '),
                      () => openTab(1),
                    ),
                  ],
                const SizedBox(height: 24),
                SectionHeading(
                  'Upcoming Entertainment',
                  'See all',
                  onTap: openEntertainment,
                ),
                if (upcomingPlans.isEmpty)
                  const EmptyStateText('No upcoming entertainment plans.')
                else
                  for (final (index, plan)
                      in upcomingPlans.take(3).indexed) ...[
                    if (index > 0) const SizedBox(height: 8),
                    _Preview(
                      recordIcon(plan),
                      plan.title,
                      '${shortDate(plan)} · ${timeRange(plan)}',
                      openEntertainment,
                      highlighted: true,
                    ),
                  ],
                const SizedBox(height: 20),
                const SectionHeading('Quick Access', ''),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Shortcut(
                          Icons.track_changes,
                          'Personal Goals',
                          openGoals,
                          detail: activeGoals.isEmpty
                              ? null
                              : percent(
                                  activeGoals.first.number('current'),
                                  activeGoals.first.number('target'),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Shortcut(
                          Icons.calendar_today_outlined,
                          'Calendar',
                          openCalendar,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Future<void> _editName(BuildContext context, PlannerViewModel model) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(model.displayName),
    );
    if (name != null) {
      try {
        await model.setDisplayName(name);
        if (context.mounted) {
          context.read<FeedbackController>().show(FeedbackKind.updated);
        }
      } catch (_) {
        if (context.mounted) {
          context.read<FeedbackController>().show(
            FeedbackKind.error,
            text: updateFailedMessage,
          );
        }
      }
    }
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);
  final String name;
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Personalise your greeting'),
    content: TextField(
      controller: controller,
      maxLength: 24,
      decoration: const InputDecoration(labelText: 'Name'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, controller.text.trim()),
        child: const Text('Save'),
      ),
    ],
  );
}

List<PlannerRecord> _upcoming(List<PlannerRecord> records, DateTime now) {
  String startsAt(PlannerRecord record) =>
      '${record.date}T${record.text('start')}';
  final currentMinute = now.toIso8601String().substring(0, 16);
  final upcoming =
      records
          .where(
            (record) =>
                !record.completed &&
                startsAt(record).compareTo(currentMinute) >= 0,
          )
          .toList()
        ..sort((first, second) => startsAt(first).compareTo(startsAt(second)));
  return upcoming;
}

class _LifestyleOverview extends StatelessWidget {
  const _LifestyleOverview(this.tiles);
  final List<_OverviewTile> tiles;

  @override
  Widget build(BuildContext context) => FlowCard(
    gradient: flowGradient,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Lifestyle Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.dashboard_outlined, color: lavender, size: 19),
          ],
        ),
        for (var index = 0; index < tiles.length; index += 2) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: tiles[index]),
              const SizedBox(width: 8),
              Expanded(child: tiles[index + 1]),
            ],
          ),
        ],
      ],
    ),
  );
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile(this.icon, this.label, this.value, this.onTap);

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: lavender.withValues(alpha: .10),
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 82,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: lavender, size: 17),
              const SizedBox(height: 3),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: const TextStyle(color: lavender, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Preview extends StatelessWidget {
  const _Preview(
    this.icon,
    this.title,
    this.subtitle,
    this.onTap, {
    this.highlighted = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => FlowCard(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    color: highlighted ? tinted : Colors.white,
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: blue, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
        ),
        if (highlighted) const Icon(Icons.chevron_right, color: navy, size: 18),
      ],
    ),
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.title, this.onTap, {this.detail});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? detail;

  @override
  Widget build(BuildContext context) => FlowCard(
    onTap: onTap,
    child: Column(
      children: [
        Icon(icon, color: navy, size: 21),
        const SizedBox(height: 7),
        Text(
          title,
          style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
        ),
        if (detail != null) smallText(detail!),
      ],
    ),
  );
}

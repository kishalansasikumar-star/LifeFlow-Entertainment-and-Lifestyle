import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/planner_record.dart';
import '../viewmodels/lifeflow_view_model.dart';
import '../widgets/goal_progress_card.dart';
import 'calendar_screen.dart';
import 'record_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.dark,
    required this.changeTheme,
  });
  final bool dark;
  final ValueChanged<bool> changeTheme;
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final StreamSubscription<String> messages;
  @override
  void initState() {
    super.initState();
    messages = context.read<LifeFlowViewModel>().messages.stream.listen((
      message,
    ) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    });
  }

  @override
  void dispose() {
    messages.cancel();
    super.dispose();
  }

  void open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  void settings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Settings', style: Theme.of(ctx).textTheme.titleLarge),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark theme'),
                value: widget.dark,
                onChanged: (value) {
                  widget.changeTheme(value);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LifeFlowViewModel>();
    final now = DateTime.now();
    final day = dateKey(now);
    final activities = vm
        .records(RecordKind.activity)
        .where((r) => r.date == day)
        .toList();
    final habits = vm.records(RecordKind.habit);
    final goals = vm.records(RecordKind.goal);
    final next = vm.nextPlan(now);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('LifeFlow'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: settings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text('Dashboard', style: theme.textTheme.headlineMedium),
            Text(MaterialLocalizations.of(context).formatFullDate(now)),
            const SizedBox(height: 16),
            if (RecordKind.values.any((k) => vm.errorFor(k) != null))
              const Text(
                'Some data could not be loaded. Open its planner for details.',
              ),
            if (RecordKind.values.any(vm.loading))
              const LinearProgressIndicator(),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Weekly insights', style: theme.textTheme.titleLarge),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Spending this week'),
                      trailing: const Icon(Icons.chevron_right),
                      subtitle: Text(money(vm.weekSpending(now))),
                      onTap: () =>
                          open(const RecordListScreen(RecordKind.expense)),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Habits completed today'),
                      subtitle: Text(
                        '${habits.where((r) => r.habitDays.contains(day)).length} of ${habits.length}',
                      ),
                      onTap: () =>
                          open(const RecordListScreen(RecordKind.habit)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text("Today's activities", style: theme.textTheme.titleLarge),
            if (activities.isEmpty)
              const Text('No activities scheduled today.'),
            for (final row in activities)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(row.title),
                leading: Icon(
                  row.completed ? Icons.check_circle_outline : Icons.schedule,
                ),
                subtitle: Text(row.time.isEmpty ? 'Any time' : row.time),
                onTap: () => openForm(context, row.kind, record: row),
              ),
            const SizedBox(height: 12),
            Text('Next entertainment plan', style: theme.textTheme.titleLarge),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.theaters_outlined),
              title: Text(next?.title ?? 'No upcoming plan'),
              subtitle: next == null
                  ? null
                  : Text('${next.date} ${next.time} · ${next.category}'),
              onTap: () => open(const RecordListScreen(RecordKind.plan)),
            ),
            if (goals.isNotEmpty)
              GoalProgressCard(
                goals.first,
                onTap: () =>
                    openForm(context, RecordKind.goal, record: goals.first),
              ),
            const SizedBox(height: 16),
            Text('Planners', style: theme.textTheme.titleLarge),
            for (final kind in RecordKind.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(recordIcon(kind)),
                title: Text(kind.screenTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(RecordListScreen(kind)),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('Calendar'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const CalendarScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/activity_viewmodel.dart';
import '../calendar/calendar_screen.dart';
import '../daily_planner/daily_planner_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _openPlanner(BuildContext context) {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const DailyPlannerScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final planner = context.watch<ActivityViewModel>();
    final today = planner.activities
        .where((activity) => DateUtils.isSameDay(now, activity.start))
        .toList();
    final completed = today.where((activity) => activity.status == 'Completed');
    final fraction = today.isEmpty ? 0.0 : completed.length / today.length;
    final upcoming = planner.activities
        .where(
          (activity) =>
              activity.end.isAfter(now) && activity.status != 'Completed',
        )
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('LifeFlow'),
        actions: [
          IconButton(
            tooltip: 'Open calendar',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const CalendarScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            now.hour < 12
                ? 'Good morning'
                : now.hour < 18
                ? 'Good afternoon'
                : 'Good evening',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(DateFormat.yMMMMEEEEd().format(now)),
          const SizedBox(height: 20),
          Card(
            color: const Color(0xFF120B67),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openPlanner(context),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Make room for a good day.',
                      style: TextStyle(color: Colors.white),
                    ),
                    Text(
                      '${completed.length} of ${today.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Activities completed',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: fraction,
                      color: const Color(0xFF574BFF),
                      backgroundColor: Colors.white,
                      semanticsLabel: 'Daily activity progress',
                    ),
                  ],
                ),
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Up Next'),
            trailing: TextButton(
              onPressed: () => _openPlanner(context),
              child: const Text('See planner'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(upcoming?.title ?? 'No upcoming activities'),
              subtitle: upcoming == null
                  ? null
                  : Text(DateFormat.MMMd().add_jm().format(upcoming.start)),
              onTap: () => _openPlanner(context),
            ),
          ),
          if (planner.syncMessage case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(message),
            ),
        ],
      ),
    );
  }
}

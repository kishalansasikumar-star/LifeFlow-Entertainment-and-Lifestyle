import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../models/activity_model.dart';
import '../../viewmodels/activity_viewmodel.dart';
import '../daily_planner/daily_planner_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selected = DateTime.now();
  DateTime _focused = DateTime.now();

  void _edit({Activity? activity}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ActivityForm(activity: activity, date: _selected),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activities = context.watch<ActivityViewModel>().activities;
    List<Activity> onDate(DateTime date) => activities
        .where((activity) => DateUtils.isSameDay(date, activity.start))
        .toList();

    final selectedActivities = onDate(_selected);
    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('Add activity'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          TableCalendar<Activity>(
            firstDay: DateTime(1900),
            lastDay: DateTime(2100),
            focusedDay: _focused,
            selectedDayPredicate: (date) => isSameDay(date, _selected),
            eventLoader: onDate,
            headerStyle: const HeaderStyle(formatButtonVisible: false),
            onDaySelected: (selected, focused) => setState(() {
              _selected = selected;
              _focused = focused;
            }),
            onPageChanged: (focused) => _focused = focused,
          ),
          const SizedBox(height: 16),
          Text(
            DateFormat.MMMMEEEEd().format(_selected),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (selectedActivities.isEmpty)
            const ListTile(title: Text('No activities scheduled')),
          for (final activity in selectedActivities)
            Card(
              child: ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(activity.title),
                subtitle: Text(DateFormat.jm().format(activity.start)),
                onTap: () => _edit(activity: activity),
              ),
            ),
        ],
      ),
    );
  }
}

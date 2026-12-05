import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/planner_record.dart';
import '../viewmodels/lifeflow_view_model.dart';
import 'record_list_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime selected = DateTime.now();
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LifeFlowViewModel>();
    final rows = vm.schedule(dateKey(selected));
    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CalendarDatePicker(
              initialDate: selected,
              firstDate: DateTime(1900),
              lastDate: DateTime(2200, 12, 31),
              onDateChanged: (value) => setState(() => selected = value),
            ),
            Text(
              dateKey(selected),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (vm.errorFor(RecordKind.activity) != null ||
                vm.errorFor(RecordKind.plan) != null)
              const Text('Some scheduled items could not be loaded.')
            else if (vm.loading(RecordKind.activity) ||
                vm.loading(RecordKind.plan))
              const LinearProgressIndicator()
            else if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Nothing scheduled for this day.'),
              ),
            for (final row in rows)
              Card(
                child: ListTile(
                  leading: Icon(recordIcon(row.kind)),
                  title: Text(row.title),
                  subtitle: Text(
                    '${row.kind.label} · ${row.time.isEmpty ? "Any time" : row.time}',
                  ),
                  onTap: () => openForm(context, row.kind, record: row),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/activity_model.dart';
import '../../viewmodels/activity_viewmodel.dart';

class DailyPlannerScreen extends StatelessWidget {
  const DailyPlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<ActivityViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Planner'),
        actions: [
          IconButton(
            tooltip: 'Sync activities',
            onPressed: planner.sync,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Add activity'),
      ),
      body: planner.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                if (planner.syncMessage case final message?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(message),
                  ),
                if (planner.activities.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(planner.error ?? 'No activities scheduled.'),
                    ),
                  ),
                for (final activity in planner.activities)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.schedule),
                      title: Text(activity.title),
                      subtitle: Text(
                        '${DateFormat.yMMMd().add_jm().format(activity.start)}'
                        ' · ${activity.status}',
                      ),
                      onTap: () => _edit(context, activity),
                      trailing: IconButton(
                        tooltip: 'Delete activity',
                        onPressed: () => _delete(context, planner, activity),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _edit(BuildContext context, [Activity? activity]) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ActivityForm(activity: activity)),
    );
  }

  Future<void> _delete(
    BuildContext context,
    ActivityViewModel planner,
    Activity activity,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text(activity.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await planner.delete(activity.id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete the activity.')),
      );
    }
  }
}

class ActivityForm extends StatefulWidget {
  const ActivityForm({super.key, this.activity, this.date});

  final Activity? activity;
  final DateTime? date;

  @override
  State<ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends State<ActivityForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late String _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final activity = widget.activity;
    _title = TextEditingController(text: activity?.title);
    _description = TextEditingController(text: activity?.description);
    _date = activity?.start ?? widget.date ?? DateTime.now();
    _start = activity == null
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay.fromDateTime(activity.start);
    _end = activity == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay.fromDateTime(activity.end);
    _status = activity?.status ?? 'Pending';
  }

  DateTime _at(TimeOfDay time) =>
      DateTime(_date.year, _date.month, _date.day, time.hour, time.minute);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_at(_end).isAfter(_at(_start))) {
      _message('End time must be later than start time.');
      return;
    }
    final planner = context.read<ActivityViewModel>();
    setState(() => _saving = true);
    try {
      await planner.save(
        Activity(
          id: widget.activity?.id ?? const Uuid().v4(),
          title: _title.text.trim(),
          description: _description.text.trim(),
          start: _at(_start),
          end: _at(_end),
          status: _status,
        ),
        isNew: widget.activity == null,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      _message('Could not save the activity.');
      setState(() => _saving = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.activity == null ? 'Add activity' : 'Edit activity'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Activity title'),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Enter an activity title'
                  : null,
            ),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              trailing: Text(DateFormat.yMMMd().format(_date)),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2100),
                );
                if (date != null && mounted) setState(() => _date = date);
              },
            ),
            _timePicker('Start time', _start, (value) => _start = value),
            _timePicker('End time', _end, (value) => _end = value),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                for (final status in ['Pending', 'In Progress', 'Completed'])
                  DropdownMenuItem(value: status, child: Text(status)),
              ],
              onChanged: (status) => setState(() => _status = status!),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save activity'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timePicker(
    String title,
    TimeOfDay value,
    ValueChanged<TimeOfDay> set,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: Text(value.format(context)),
      onTap: () async {
        final time = await showTimePicker(context: context, initialTime: value);
        if (time != null && mounted) setState(() => set(time));
      },
    );
  }
}

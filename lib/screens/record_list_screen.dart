import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/planner_record.dart';
import '../viewmodels/lifeflow_view_model.dart';
import '../widgets/goal_progress_card.dart';
import 'record_form_screen.dart';

IconData recordIcon(RecordKind kind) => switch (kind) {
  RecordKind.activity => Icons.event_note_outlined,
  RecordKind.habit => Icons.repeat,
  RecordKind.plan => Icons.theaters_outlined,
  RecordKind.expense => Icons.account_balance_wallet_outlined,
  RecordKind.goal => Icons.flag_outlined,
};

void openForm(
  BuildContext context,
  RecordKind kind, {
  PlannerRecord? record,
  DateTime? date,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => RecordFormScreen(kind, record: record, initialDate: date),
    ),
  );
}

class RecordListScreen extends StatefulWidget {
  const RecordListScreen(this.kind, {super.key});
  final RecordKind kind;
  @override
  State<RecordListScreen> createState() => _RecordListScreenState();
}

class _RecordListScreenState extends State<RecordListScreen> {
  String query = '';
  String filter = 'All';
  DateTime habitDate = DateTime.now();

  Future<void> remove(PlannerRecord record) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${record.title}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      context.read<LifeFlowViewModel>().delete(record);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LifeFlowViewModel>();
    final kind = widget.kind;
    final rows = vm
        .records(kind)
        .where(
          (r) =>
              r.title.toLowerCase().contains(query.toLowerCase()) &&
              (filter == 'All' || r.category == filter),
        )
        .toList();
    rows.sort((a, b) {
      final byDate = kind == RecordKind.expense
          ? b.date.compareTo(a.date)
          : a.date.compareTo(b.date);
      return byDate == 0 ? a.title.compareTo(b.title) : byDate;
    });
    return Scaffold(
      appBar: AppBar(title: Text(kind.screenTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(context, kind),
        icon: const Icon(Icons.add),
        label: Text('Add ${kind.label}'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: 'Search by name',
              ),
              onChanged: (value) => setState(() => query = value),
            ),
            if (kind == RecordKind.plan || kind == RecordKind.expense)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final value in [
                      'All',
                      ...(kind == RecordKind.plan
                          ? planCategories
                          : expenseCategories),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6, top: 8),
                        child: ChoiceChip(
                          label: Text(value),
                          selected: filter == value,
                          onSelected: (_) => setState(() => filter = value),
                        ),
                      ),
                  ],
                ),
              ),
            if (kind == RecordKind.habit)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(dateKey(habitDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: habitDate,
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null && mounted) {
                    setState(() => habitDate = picked);
                  }
                },
              ),
            const SizedBox(height: 12),
            if (vm.errorFor(kind) != null)
              Text(vm.errorFor(kind)!)
            else if (vm.loading(kind))
              const Center(child: CircularProgressIndicator())
            else if (rows.isEmpty)
              Text(
                query.isNotEmpty || filter != 'All'
                    ? 'No matching records.'
                    : 'No records yet. Add your first ${kind.label.toLowerCase()}.',
              ),
            for (final r in rows)
              if (kind == RecordKind.goal)
                GoalProgressCard(
                  r,
                  onTap: () => openForm(context, kind, record: r),
                  onDelete: () => remove(r),
                )
              else
                Card(
                  child: ListTile(
                    leading: kind == RecordKind.expense
                        ? Icon(recordIcon(kind))
                        : Checkbox(
                            value: kind == RecordKind.habit
                                ? r.habitDays.contains(dateKey(habitDate))
                                : r.completed,
                            semanticLabel: 'Complete ${r.title}',
                            onChanged: (value) {
                              if (kind == RecordKind.habit) {
                                vm.markHabit(r, dateKey(habitDate), value!);
                              } else {
                                vm.markComplete(r, value!);
                              }
                            },
                          ),
                    title: Text(r.title),
                    subtitle: Text(switch (kind) {
                      RecordKind.expense =>
                        '${money(r.amountCents)} · ${r.category}\n${r.date}',
                      RecordKind.habit =>
                        '${r.weeklyCompletions(habitDate)} of 7 days this week',
                      RecordKind.plan =>
                        '${r.category} · ${r.completed ? "Completed" : "Planned"}\n${r.date} ${r.time}',
                      _ => '${r.date} ${r.time}',
                    }),
                    onTap: () => openForm(context, kind, record: r),
                    trailing: IconButton(
                      tooltip: 'Delete ${r.title}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => remove(r),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

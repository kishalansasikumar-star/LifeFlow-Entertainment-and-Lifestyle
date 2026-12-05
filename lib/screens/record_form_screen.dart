import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/planner_record.dart';
import '../viewmodels/lifeflow_view_model.dart';

class RecordFormScreen extends StatefulWidget {
  const RecordFormScreen(this.kind, {super.key, this.record, this.initialDate});
  final RecordKind kind;
  final PlannerRecord? record;
  final DateTime? initialDate;
  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final formKey = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.record?.title);
  late final amount = TextEditingController(
    text: widget.record == null
        ? ''
        : (widget.record!.amountCents / 100).toStringAsFixed(2),
  );
  late final target = TextEditingController(
    text: widget.record?.target.toString(),
  );
  late final progress = TextEditingController(
    text: widget.record?.progress.toString() ?? '0',
  );
  late final unit = TextEditingController(text: widget.record?.unit);
  late DateTime date =
      DateTime.tryParse(widget.record?.date ?? '') ??
      widget.initialDate ??
      DateTime.now();
  late String time = widget.record?.time ?? '';
  late String category =
      widget.record?.category ??
      (kind == RecordKind.plan
          ? planCategories.first
          : expenseCategories.first);
  late bool completed = widget.record?.completed ?? false;
  RecordKind get kind => widget.kind;

  @override
  void dispose() {
    for (final controller in [title, amount, target, progress, unit]) {
      controller.dispose();
    }
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final record = PlannerRecord(
      id: widget.record?.id ?? '',
      kind: kind,
      title: title.text.trim(),
      date: dateKey(date),
      time: time,
      category: category,
      completed: completed,
      amountCents: parseAmount(amount.text) ?? 0,
      target: int.tryParse(target.text.trim()) ?? 0,
      progress: int.tryParse(progress.text.trim()) ?? 0,
      unit: unit.text.trim(),
    );
    context.read<LifeFlowViewModel>().save(record);
    Navigator.pop(context);
  }

  Future<void> chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  Future<void> chooseTime() async {
    final parts = time.split(':');
    final initial = time.isEmpty
        ? TimeOfDay.now()
        : TimeOfDay(
            hour: int.parse(parts.first),
            minute: int.parse(parts.last),
          );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null && mounted) {
      setState(
        () => time =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduled = kind == RecordKind.activity || kind == RecordKind.plan;
    final verb = widget.record == null ? 'Add' : 'Edit';
    return Scaffold(
      appBar: AppBar(title: Text('$verb ${kind.label}')),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: title,
                decoration: InputDecoration(labelText: '${kind.label} name'),
                textCapitalization: TextCapitalization.sentences,
                validator: requiredText,
              ),
              if (kind == RecordKind.expense || kind == RecordKind.plan)
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items:
                      (kind == RecordKind.plan
                              ? planCategories
                              : expenseCategories)
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setState(() => category = value!),
                ),
              if (kind != RecordKind.habit)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: Text(kind == RecordKind.goal ? 'Deadline' : 'Date'),
                  subtitle: Text(dateKey(date)),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: chooseDate,
                ),
              if (scheduled) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: const Text('Time'),
                  subtitle: Text(time.isEmpty ? 'Any time' : time),
                  onTap: chooseTime,
                  trailing: time.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear time',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => time = ''),
                        ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Completed'),
                  value: completed,
                  onChanged: (value) => setState(() => completed = value),
                ),
              ],
              if (kind == RecordKind.expense)
                TextFormField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Amount (Rs.)'),
                  validator: (v) => parseAmount(v ?? '') == null
                      ? 'Enter a positive amount with up to two decimal places.'
                      : null,
                ),
              if (kind == RecordKind.goal) ...[
                TextFormField(
                  controller: target,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Target'),
                  validator: (v) => (int.tryParse(v?.trim() ?? '') ?? 0) <= 0
                      ? 'Enter a positive whole number.'
                      : null,
                ),
                TextFormField(
                  controller: unit,
                  decoration: const InputDecoration(
                    labelText: 'Unit (e.g. books)',
                  ),
                  validator: requiredText,
                ),
                TextFormField(
                  controller: progress,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Current progress',
                  ),
                  validator: (v) {
                    final number = int.tryParse(v?.trim() ?? '');
                    if (number == null ||
                        number < 0 ||
                        number > (int.tryParse(target.text.trim()) ?? 0)) {
                      return 'Enter progress between zero and the target.';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(onPressed: save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}

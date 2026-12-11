import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../utils/validators.dart';
import '../../viewmodels/planner_viewmodel.dart';
import 'design.dart';

const recordNames = {
  RecordType.activity: 'activity',
  RecordType.habit: 'habit',
  RecordType.entertainment: 'entertainment plan',
  RecordType.expense: 'expense',
  RecordType.goal: 'personal goal',
};

Map<String, dynamic> goalProgressFields(
  double current,
  double target,
  PlannerRecord? previous,
) {
  final completed = current == target;
  final previousReached = previous?.text('reached') ?? '';
  return {
    'current': current,
    'status': completed ? 'Completed' : 'Active',
    'reached': !completed
        ? ''
        : previous?.completed == true && previousReached.isNotEmpty
        ? previousReached
        : dateKey(DateTime.now()),
  };
}

class RecordActions extends StatelessWidget {
  const RecordActions(this.record, this.label, {super.key});

  final PlannerRecord record;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox.square(
        dimension: 48,
        child: IconButton(
          tooltip: 'Edit $label',
          icon: const Icon(Icons.edit_outlined, color: navy, size: 20),
          onPressed: () => openRecordForm(context, record.type, record: record),
        ),
      ),
      const SizedBox(width: 4),
      SizedBox.square(
        dimension: 48,
        child: IconButton(
          tooltip: 'Delete $label',
          icon: const Icon(Icons.delete_outline, color: danger, size: 20),
          onPressed: () => confirmRecordDelete(context, record),
        ),
      ),
    ],
  );
}

Future<void> openRecordForm(
  BuildContext context,
  RecordType type, {
  DateTime? date,
  PlannerRecord? record,
}) async {
  final model = Provider.of<PlannerViewModel>(context, listen: false);
  final feedback = context.read<FeedbackController>();
  final pendingSync = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    barrierColor: navy.withValues(alpha: .34),
    builder: (_) => ChangeNotifierProvider.value(
      value: model,
      child: feedbackScope(RecordForm(type, record, date)),
    ),
  );
  if (pendingSync != null) {
    feedback.show(
      record == null ? FeedbackKind.saved : FeedbackKind.updated,
      pendingSync: pendingSync,
    );
  }
}

Future<void> confirmRecordDelete(
  BuildContext context,
  PlannerRecord record,
) async {
  final accepted = await showDialog<bool>(
    context: context,
    barrierColor: navy.withValues(alpha: .34),
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delete ${recordNames[record.type]}?',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            smallText(
              '“${record.title}” will be removed. This action cannot be undone.',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FlowButton(
                    'Cancel',
                    () => Navigator.pop(dialogContext),
                    secondary: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: danger,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (accepted != true || !context.mounted) return;
  final model = Provider.of<PlannerViewModel>(context, listen: false);
  final feedback = context.read<FeedbackController>();
  try {
    final pendingSync = await model.delete(record);
    feedback.show(FeedbackKind.deleted, pendingSync: pendingSync);
  } catch (_) {
    feedback.show(
      FeedbackKind.error,
      text: 'Failed to delete. Please try again.',
    );
  }
}

class RecordForm extends StatefulWidget {
  const RecordForm(this.type, this.record, this.initialDate, {super.key});
  final RecordType type;
  final PlannerRecord? record;
  final DateTime? initialDate;

  @override
  State<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<RecordForm> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController notes;
  late final TextEditingController target;
  late final TextEditingController current;
  late final TextEditingController unit;
  late DateTime date;
  late String start;
  late String end;
  late String status;
  late String category;
  late String frequency;
  late String reminder;
  late int habitIcon;
  bool saving = false;
  String? error;

  RecordType get type => widget.type;
  PlannerRecord? get record => widget.record;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: record?.title);
    notes = TextEditingController(text: record?.text('notes'));
    target = TextEditingController(text: record == null ? '' : _targetText());
    current = TextEditingController(
      text: record == null ? '' : record!.number('current').toString(),
    );
    unit = TextEditingController(text: record?.text('unit'));
    date =
        DateTime.tryParse(record?.date ?? '') ??
        widget.initialDate ??
        DateTime.now();
    start = _value('start', '08:00');
    end = _value('end', '09:00');
    status = _value(
      'status',
      type == RecordType.entertainment ? 'Upcoming' : 'Pending',
    );
    category = _value(
      'category',
      type == RecordType.entertainment ? 'Movies' : 'Food',
    );
    frequency = _value('frequency', 'Every day');
    reminder = _value('reminder', '');
    habitIcon = record?.number('icon').toInt() ?? 0;
  }

  String _value(String key, String fallback) {
    final value = record?.text(key) ?? '';
    return value.isEmpty ? fallback : value;
  }

  String _targetText() {
    if (type == RecordType.habit) return record!.text('target');
    if (type == RecordType.expense) {
      return record!.number('amount').toStringAsFixed(2);
    }
    if (type == RecordType.goal) {
      return record!.number('target').toString();
    }
    return '';
  }

  @override
  void dispose() {
    name.dispose();
    notes.dispose();
    target.dispose();
    current.dispose();
    unit.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => _DatePicker(date),
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  Future<void> chooseTime(String initial, ValueChanged<String> apply) async {
    final parts = (initial.isEmpty ? '21:00' : initial).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts.first),
        minute: int.parse(parts.last),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(
        () => apply(
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
        ),
      );
    }
  }

  Future<void> chooseOption(
    String heading,
    List<String> options,
    ValueChanged<String> apply,
  ) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              flowTitle(heading),
              const SizedBox(height: 14),
              for (final option in options) ...[
                FlowButton(
                  option,
                  () => Navigator.pop(sheetContext, option),
                  secondary: true,
                ),
                const SizedBox(height: 6),
              ],
              FlowButton(
                'Cancel',
                () => Navigator.pop(sheetContext),
                secondary: true,
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => apply(picked));
  }

  Future<void> save() async {
    if (saving || !formKey.currentState!.validate()) return;
    final goalNumber = double.tryParse(target.text.trim());
    final progress = double.tryParse(current.text.trim());
    if (type == RecordType.activity && end.compareTo(start) <= 0) {
      setState(() => error = 'End time must be later than start time.');
      return;
    }
    if (type == RecordType.goal &&
        (goalNumber == null || progress == null || progress > goalNumber)) {
      setState(
        () => error = 'Current progress must be between zero and the target.',
      );
      return;
    }

    final fields = <String, dynamic>{
      'title': name.text.trim(),
      'notes': notes.text.trim(),
      'date': dateKey(date),
    };
    switch (type) {
      case RecordType.activity:
        fields.addAll({'start': start, 'end': end, 'status': status});
      case RecordType.entertainment:
        fields.addAll({'start': start, 'status': status, 'category': category});
      case RecordType.habit:
        fields.addAll({
          'target': target.text.trim(),
          'frequency': frequency,
          'icon': habitIcon,
          'reminder': reminder,
        });
      case RecordType.expense:
        fields.addAll({
          'amount': double.parse(target.text.trim()),
          'category': category,
        });
      case RecordType.goal:
        fields.addAll({
          'target': goalNumber!,
          'unit': unit.text.trim(),
          ...goalProgressFields(progress!, goalNumber, record),
        });
      case RecordType.completion:
        return;
    }

    final model = Provider.of<PlannerViewModel>(context, listen: false);
    final feedback = context.read<FeedbackController>();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final pendingSync = await model.save(type, fields, id: record?.id);
      if (!mounted) return;
      Navigator.pop(context, pendingSync);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      feedback.show(
        FeedbackKind.error,
        text: record == null
            ? 'Failed to save. Please try again.'
            : updateFailedMessage,
      );
    }
  }

  Widget input(
    String label,
    TextEditingController controller, {
    String? hint,
    String? Function(String?)? validator,
    TextInputType? keyboard,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      const SizedBox(height: 5),
      TextFormField(
        controller: controller,
        decoration: InputDecoration(hintText: hint),
        validator: validator,
        keyboardType: keyboard,
      ),
    ],
  );

  Widget pick(String label, String value, IconData icon, VoidCallback onTap) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 5),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(suffixIcon: Icon(icon, color: blue)),
              child: Text(value, style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      );

  Widget pair(Widget first, Widget second) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: first),
      const SizedBox(width: 10),
      Expanded(child: second),
    ],
  );

  Widget pickDate([String label = 'Date *']) =>
      pick(label, dateLabel(date), Icons.calendar_today_outlined, chooseDate);

  Widget pickCategory() => pick(
    'Category *',
    category,
    Icons.chevron_right,
    () => chooseOption(
      'Choose a category',
      type == RecordType.expense ? expenseCategories : entertainmentCategories,
      (value) => category = value,
    ),
  );

  Widget statusButtons(List<String> options) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          for (final option in options)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FlowButton(
                  option,
                  () => setState(() => status = option),
                  secondary: option != status,
                  labelFontSize: type == RecordType.activity ? 12 : null,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 4),
      smallText(status),
    ],
  );

  List<Widget> fields() {
    const numeric = TextInputType.numberWithOptions(decimal: true);
    switch (type) {
      case RecordType.activity:
        return [
          input('Description', notes),
          pickDate(),
          pair(
            pick(
              'Start time *',
              start,
              Icons.access_time,
              () => chooseTime(start, (time) => start = time),
            ),
            pick(
              'End time *',
              end,
              Icons.access_time,
              () => chooseTime(end, (time) => end = time),
            ),
          ),
          statusButtons(['Pending', 'In Progress', 'Completed']),
        ];
      case RecordType.entertainment:
        return [
          pickCategory(),
          pair(
            pickDate(),
            pick(
              'Time *',
              start,
              Icons.access_time,
              () => chooseTime(start, (time) => start = time),
            ),
          ),
          input('Notes', notes),
          statusButtons(['Upcoming', 'Completed']),
        ];
      case RecordType.habit:
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Habit icon *'),
              Row(
                children: [
                  for (var index = 0; index < habitIcons.length; index++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8, top: 6),
                        child: IconButton(
                          tooltip: [
                            'Water',
                            'Reading',
                            'Check',
                            'Target',
                          ][index],
                          style: IconButton.styleFrom(
                            backgroundColor: index == habitIcon
                                ? tinted
                                : lavender,
                            foregroundColor: blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => setState(() => habitIcon = index),
                          icon: Icon(habitIcons[index]),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          pick(
            'Frequency *',
            frequency,
            Icons.chevron_right,
            () => chooseOption(
              'Choose a frequency',
              frequencies,
              (value) => frequency = value,
            ),
          ),
          input(
            'Daily target *',
            target,
            hint: 'Example: 20 minutes',
            validator: requiredText,
          ),
          pick(
            'Reminder time (saved only)',
            reminder.isEmpty ? 'Choose a time' : reminder,
            Icons.access_time,
            () => chooseOption('Choose a reminder', [
              '07:00',
              '12:00',
              '18:00',
              '21:00',
            ], (value) => reminder = value),
          ),
        ];
      case RecordType.expense:
        return [
          input(
            'Amount (Rs) *',
            target,
            keyboard: numeric,
            validator: validNumber,
          ),
          pickCategory(),
          pickDate(),
          input('Notes', notes),
        ];
      case RecordType.goal:
        return [
          input('Description', notes),
          pair(
            input(
              'Target value *',
              target,
              hint: '10',
              keyboard: numeric,
              validator: validNumber,
            ),
            input(
              'Current progress *',
              current,
              keyboard: numeric,
              validator: (value) => validNumber(value, allowZero: true),
            ),
          ),
          input('Measurement unit', unit, hint: 'e.g. books, hours or Rs'),
          pickDate('Deadline *'),
        ];
      case RecordType.completion:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = recordNames[type]!;
    final label = type == RecordType.goal
        ? 'Goal title'
        : '${title[0].toUpperCase()}${title.substring(1)} name';
    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 15, 20, 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${record == null ? 'Add' : 'Edit'} $title',
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: blue),
                      onPressed: saving ? null : () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const FeedbackSlot(
                  padding: EdgeInsets.only(bottom: 8),
                  reveal: true,
                ),
                input(
                  '$label *',
                  name,
                  hint: 'Enter a name',
                  validator: requiredText,
                ),
                for (final field in fields()) ...[
                  const SizedBox(height: 12),
                  field,
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: const TextStyle(color: danger)),
                ],
                const SizedBox(height: 16),
                if (saving)
                  const Center(child: CircularProgressIndicator())
                else
                  pair(
                    FlowButton(
                      'Cancel',
                      () => Navigator.pop(context),
                      secondary: true,
                    ),
                    FlowButton('Save', save),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DatePicker extends StatefulWidget {
  const _DatePicker(this.initial);
  final DateTime initial;

  @override
  State<_DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends State<_DatePicker> {
  late DateTime selected = widget.initial;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          flowTitle('Choose a date'),
          CalendarDatePicker(
            initialDate: selected,
            firstDate: DateTime(1900),
            lastDate: DateTime(2200),
            onDateChanged: (value) => selected = value,
          ),
          FlowButton(
            'Confirm selection',
            () => Navigator.pop(context, selected),
          ),
          const SizedBox(height: 8),
          FlowButton('Cancel', () => Navigator.pop(context), secondary: true),
        ],
      ),
    ),
  );
}

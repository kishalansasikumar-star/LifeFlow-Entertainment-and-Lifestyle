enum RecordKind {
  activity('activities', 'Daily Planner', 'Activity'),
  habit('habits', 'Habit Tracker', 'Habit'),
  plan('entertainmentPlans', 'Entertainment Planner', 'Entertainment Plan'),
  expense('expenses', 'Lifestyle Expense Tracker', 'Expense'),
  goal('goals', 'Personal Goals', 'Goal');

  const RecordKind(this.collection, this.screenTitle, this.label);
  final String collection;
  final String screenTitle;
  final String label;
}

const planCategories = ['Movies', 'Gaming', 'Hobbies'];
const expenseCategories = [
  'Food',
  'Entertainment',
  'Subscriptions',
  'Shopping',
  'Hobbies',
  'Other',
];

String dateKey(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}

// Dates and times are local calendar values. An empty time means "any time".
class PlannerRecord {
  const PlannerRecord({
    required this.id,
    required this.kind,
    required this.title,
    this.date = '',
    this.time = '',
    this.category = '',
    this.completed = false,
    this.amountCents = 0,
    this.target = 0,
    this.progress = 0,
    this.unit = '',
    this.habitDays = const [],
  });
  final String id, title, date, time, category, unit;
  final RecordKind kind;
  final bool completed;
  final int amountCents, target, progress;
  final List<String> habitDays;

  factory PlannerRecord.fromMap(
    String id,
    RecordKind kind,
    Map<String, dynamic> data,
  ) {
    return PlannerRecord(
      id: id,
      kind: kind,
      title: data['title'] as String,
      date: data['date'] as String? ?? '',
      time: data['time'] as String? ?? '',
      category: data['category'] as String? ?? '',
      completed: data['completed'] as bool? ?? false,
      amountCents: data['amountCents'] as int? ?? 0,
      target: data['target'] as int? ?? 0,
      progress: data['progress'] as int? ?? 0,
      unit: data['unit'] as String? ?? '',
      habitDays: List<String>.from(data['habitDays'] ?? []),
    );
  }

  Map<String, dynamic> formFields() {
    final data = <String, dynamic>{'title': title};
    switch (kind) {
      case RecordKind.activity:
      case RecordKind.plan:
        data.addAll({'date': date, 'time': time, 'completed': completed});
        if (kind == RecordKind.plan) data['category'] = category;
      case RecordKind.expense:
        data.addAll({
          'date': date,
          'category': category,
          'amountCents': amountCents,
        });
      case RecordKind.goal:
        data.addAll({
          'date': date,
          'target': target,
          'progress': progress,
          'unit': unit,
        });
      case RecordKind.habit:
        break; // Completion dates are updated separately from the habit name.
    }
    return data;
  }

  int weeklyCompletions(DateTime selected) {
    final monday = DateTime(
      selected.year,
      selected.month,
      selected.day - selected.weekday + 1,
    );
    return List.generate(
      7,
      (i) => dateKey(DateTime(monday.year, monday.month, monday.day + i)),
    ).where(habitDays.contains).length;
  }
}

String? requiredText(String? value) =>
    value == null || value.trim().isEmpty ? 'Please enter a value.' : null;

int? parseAmount(String value) {
  final clean = value.trim();
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(clean)) return null;
  final parts = clean.split('.');
  final cents =
      int.parse(parts.first) * 100 +
      (parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0);
  return cents > 0 ? cents : null;
}

String money(int cents) => 'Rs. ${(cents / 100).toStringAsFixed(2)}';

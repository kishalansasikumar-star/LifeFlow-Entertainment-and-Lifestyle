enum RecordType {
  activity('activities'),
  habit('habits'),
  entertainment('entertainment'),
  expense('expenses'),
  goal('goals'),
  completion('habitCompletions');

  const RecordType(this.collection);
  final String collection;
}

// The planners share the same small record shape.
class PlannerRecord {
  const PlannerRecord(this.id, this.type, this.fields);

  final String id;
  final RecordType type;
  final Map<String, dynamic> fields;

  factory PlannerRecord.fromJson(
    String id,
    RecordType type,
    Map<String, dynamic> json,
  ) => PlannerRecord(id, type, json);

  Map<String, dynamic> toJson() => fields;

  String text(String key) => fields[key] as String? ?? '';
  double number(String key) => (fields[key] as num?)?.toDouble() ?? 0;
  String get title => text('title');
  String get date => text('date');
  String get scheduleKey => "${date}T${text('start')}";
  bool get completed => text('status') == 'Completed';
}

String dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime weekStart(DateTime date) =>
    DateTime(date.year, date.month, date.day - date.weekday + 1);

DateTime dayAfter(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

String habitCompletionId(String habitId, DateTime date) =>
    '${habitId}_${dateKey(date)}';

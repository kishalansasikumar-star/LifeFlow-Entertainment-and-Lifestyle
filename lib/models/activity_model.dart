class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.description,
    required this.start,
    required this.end,
    required this.status,
  });

  final String id;
  final String title;
  final String description;
  final DateTime start;
  final DateTime end;
  final String status;

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    start: DateTime.parse(json['start'] as String).toLocal(),
    end: DateTime.parse(json['end'] as String).toLocal(),
    status: json['status'] as String,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    'status': status,
  };
}

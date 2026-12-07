import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/models/activity_model.dart';

void main() {
  test('Activity preserves its scheduled times and status through JSON', () {
    final activity = Activity(
      id: 'activity-1',
      title: 'Evening walk',
      description: 'Riverside park',
      start: DateTime(2026, 12, 7, 17, 30),
      end: DateTime(2026, 12, 7, 18),
      status: 'Completed',
    );

    final restored = Activity.fromJson({
      'id': activity.id,
      ...activity.toJson(),
    });

    expect(restored.id, activity.id);
    expect(restored.start, activity.start);
    expect(restored.end, activity.end);
    expect(restored.status, 'Completed');
  });
}

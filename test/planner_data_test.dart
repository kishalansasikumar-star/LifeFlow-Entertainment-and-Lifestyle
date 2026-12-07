import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/models/planner_record.dart';
import 'package:lifeflow/utils/app_constants.dart';
import 'package:lifeflow/utils/validators.dart';

void main() {
  test(
    'Habit completion IDs are distinct for the same habit on different days',
    () {
      final monday = DateTime(2026, 12, 7);
      final wednesday = dayAfter(monday, 2);
      expect(habitCompletionId('read', monday), 'read_2026-12-07');
      expect(habitCompletionId('read', wednesday), 'read_2026-12-09');
      expect(weekStart(wednesday), monday);
    },
  );

  test('Progress and expense validation handle normal and invalid values', () {
    expect(percent(2, 3), '67%');
    expect(percent(0, 0), '0%');
    expect(percent(12, 12), '100%');
    expect(validNumber('12.50'), isNull);
    for (final value in ['', '-1', '0', 'NaN', 'Infinity']) {
      expect(validNumber(value), isNotNull);
    }
  });

  test('A moved activity serialises the new calendar date', () {
    final record = PlannerRecord.fromJson('walk', RecordType.activity, {
      'title': 'Evening walk',
      'date': '2026-12-09',
      'start': '17:30',
      'end': '18:00',
      'status': 'Pending',
    });
    expect(record.toJson()['date'], '2026-12-09');
    expect(timeRange(record), '17:30–18:00');
  });
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/widgets/custom/flow_navigation.dart';

void main() {
  testWidgets('Bottom tabs follow the confirmed order and open on tap', (
    tester,
  ) async {
    var selected = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: FlowNavigation(0, (index) => selected = index),
        ),
      ),
    );
    const labels = [
      'Home',
      'Daily Planner',
      'Entertainment',
      'Habit',
      'Expenses',
    ];
    for (var index = 1; index < labels.length; index++) {
      expect(
        tester.getCenter(find.text(labels[index - 1])).dx,
        lessThan(tester.getCenter(find.text(labels[index])).dx),
      );
    }
    await tester.tap(find.text('Expenses'));
    expect(selected, 4);
  });
}

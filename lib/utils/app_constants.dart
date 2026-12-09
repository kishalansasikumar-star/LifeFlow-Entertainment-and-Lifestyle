// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/planner_record.dart';

const entertainmentCategories = ['Movies', 'Gaming', 'Hobbies', 'Events'];
const entertainmentIcons = [
  Icons.movie_creation_outlined,
  Icons.sports_esports_outlined,
  Icons.menu_book,
  Icons.confirmation_number_outlined,
];
const expenseCategories = [
  'Food',
  'Entertainment',
  'Subscriptions',
  'Shopping',
  'Hobbies',
  'Other',
];
const expenseIcons = [
  Icons.restaurant,
  Icons.movie_creation_outlined,
  Icons.swap_horiz,
  Icons.shopping_bag_outlined,
  Icons.palette_outlined,
  Icons.account_balance_wallet_outlined,
];
const habitIcons = [
  Icons.water_drop_outlined,
  Icons.menu_book,
  Icons.check_circle_outline,
  Icons.track_changes,
];
const frequencies = [
  'Every day',
  'Weekdays',
  'Monday, Wednesday, Friday',
  'Weekends',
];

String money(double value) => 'Rs ${NumberFormat('#,##0.00').format(value)}';
String compactNumber(double value) => NumberFormat('#,##0.##').format(value);
String dateLabel(DateTime date) => DateFormat('d MMMM yyyy').format(date);
String shortDate(PlannerRecord record) {
  final date = DateTime.tryParse(record.date);
  return date == null ? '' : DateFormat('d MMM').format(date);
}

String timeRange(PlannerRecord record) {
  final start = record.text('start');
  final end = record.text('end');
  return end.isEmpty ? start : '$start–$end';
}

double fraction(num done, num total) =>
    total <= 0 ? 0 : (done / total).clamp(0, 1).toDouble();
String percent(num done, num total) =>
    '${(fraction(done, total) * 100).toStringAsFixed(0)}%';

IconData categoryIcon(
  String category,
  List<String> categories,
  List<IconData> icons,
) {
  final index = categories.indexOf(category);
  return index < 0 ? icons.last : icons[index];
}

IconData recordIcon(PlannerRecord record) {
  if (record.type == RecordType.entertainment) {
    return categoryIcon(
      record.text('category'),
      entertainmentCategories,
      entertainmentIcons,
    );
  }
  if (record.type == RecordType.expense) {
    return categoryIcon(
      record.text('category'),
      expenseCategories,
      expenseIcons,
    );
  }
  if (record.type == RecordType.habit) {
    return habitIcons[record
        .number('icon')
        .toInt()
        .clamp(0, habitIcons.length - 1)];
  }
  return Icons.calendar_month_outlined;
}

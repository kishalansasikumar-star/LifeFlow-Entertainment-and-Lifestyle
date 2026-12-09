// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen(this.onBack, {super.key});
  final VoidCallback onBack;
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime selected = DateTime.now();
  late DateTime month = DateTime(selected.year, selected.month);

  void moveMonth(int amount) => setState(() {
    month = DateTime(month.year, month.month + amount);
    selected = month;
  });

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final first = weekStart(month);
      final last = DateTime(month.year, month.month + 1, 0);
      final weeks = ((month.weekday - 1 + last.day) / 7).ceil();
      final agenda = model.agenda(selected);
      final isToday = dateKey(selected) == dateKey(DateTime.now());
      void add() =>
          openRecordForm(context, RecordType.activity, date: selected);
      return Column(
        children: [
          ScreenHeading(
            'Calendar',
            'Your days, brought together.',
            onBack: widget.onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('calendar'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                FlowCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Previous month',
                            color: blue,
                            icon: const Icon(Icons.chevron_left),
                            onPressed: () => moveMonth(-1),
                          ),
                          Text(
                            DateFormat('MMMM yyyy').format(month),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            color: blue,
                            icon: const Icon(Icons.chevron_right),
                            onPressed: () => moveMonth(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final letter in 'MTWTFSS'.split(''))
                            Expanded(
                              child: Center(
                                child: Text(
                                  letter,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (var row = 0; row < weeks; row++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              for (var column = 0; column < 7; column++)
                                Expanded(
                                  child: _day(
                                    dayAfter(first, row * 7 + column),
                                    model,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const _Marker(false),
                          const SizedBox(width: 4),
                          const Text(
                            'Activities',
                            style: TextStyle(fontSize: 11, color: navy),
                          ),
                          const SizedBox(width: 13),
                          const _Marker(true),
                          const SizedBox(width: 4),
                          const Text(
                            'Entertainment',
                            style: TextStyle(fontSize: 11, color: navy),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                SectionHeading(
                  '${isToday ? 'Today, ' : ''}${DateFormat('d MMMM').format(selected)}',
                  "Today's Plan",
                ),
                if (agenda.isEmpty)
                  const EmptyStateText('Nothing is planned for this date.'),
                for (final record in agenda) ...[
                  FlowCard(
                    onTap: () =>
                        openRecordForm(context, record.type, record: record),
                    child: Row(
                      children: [
                        Icon(recordIcon(record), color: blue),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              smallText(
                                '${timeRange(record)} · ${record.type == RecordType.activity ? 'Activity' : 'Entertainment'}',
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: blue),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 6),
                FlowButton('Add activity', add),
                TextButton(
                  onPressed: () => setState(() {
                    selected = DateTime.now();
                    month = DateTime(selected.year, selected.month);
                  }),
                  child: const Text('Back to today'),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _day(DateTime date, PlannerViewModel model) {
    final active = dateKey(date) == dateKey(selected);
    final today = dateKey(date) == dateKey(DateTime.now());
    final agenda = model.agenda(date);
    final hasActivity = agenda.any((item) => item.type == RecordType.activity);
    final hasEntertainment = agenda.any(
      (item) => item.type == RecordType.entertainment,
    );
    return Semantics(
      label: dateLabel(date),
      selected: active,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() {
          selected = date;
          month = DateTime(date.year, date.month);
        }),
        child: Ink(
          height: 45,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: active ? lavender : Colors.white,
            border: Border.all(
              color: active ? blue : (today ? line : Colors.transparent),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${date.day}',
                style: TextStyle(
                  color: date.month == month.month ? ink : muted,
                  fontWeight: today ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasActivity) const _Marker(false, size: 4),
                  if (hasActivity && hasEntertainment) const SizedBox(width: 3),
                  if (hasEntertainment) const _Marker(true, size: 4),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker(this.square, {this.size = 8});
  final bool square;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: navy,
      shape: square ? BoxShape.rectangle : BoxShape.circle,
    ),
  );
}

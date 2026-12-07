import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class ExpenseScreen extends StatelessWidget {
  const ExpenseScreen(this.onBack, {super.key});
  final VoidCallback onBack;

  static const colors = [
    primaryBlue,
    navy,
    blue,
    Color(0xFF7B7BFA),
    Color(0xFFAAA8FF),
    Color(0xFFDAD9FF),
  ];

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final today = DateTime.now();
      final weekly = model.expensesForWeek(today);
      final recent = [...model.records(RecordType.expense)]
        ..sort((a, b) {
          final byDate = b.date.compareTo(a.date);
          return byDate == 0 ? b.id.compareTo(a.id) : byDate;
        });
      final total = weekly.fold<double>(
        0,
        (sum, record) => sum + record.number('amount'),
      );
      final todayTotal = weekly
          .where((item) => item.date == dateKey(today))
          .fold<double>(0, (sum, record) => sum + record.number('amount'));
      final byCategory = [
        for (final category in expenseCategories)
          weekly
              .where((item) => item.text('category') == category)
              .fold<double>(0, (sum, item) => sum + item.number('amount')),
      ];
      final monday = weekStart(today);
      final format = DateFormat('d MMM');
      final range =
          '${format.format(monday)}–${format.format(dayAfter(monday, 6))}';
      void add() => openRecordForm(context, RecordType.expense);

      return Column(
        children: [
          ScreenHeading(
            'Lifestyle expenses',
            'Spend with a little more intention.',
            onBack: onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('expenses'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                FlowCard(
                  color: navy,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'THIS WEEK · ${range.toUpperCase()}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        money(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Today  ${money(todayTotal)}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          Text(
                            '${weekly.length} expenses',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FlowCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeading('Where it went', ''),
                      _spendingChart(total, byCategory),
                      const SizedBox(height: 12),
                      for (
                        var index = 0;
                        index < expenseCategories.length;
                        index += 2
                      ) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _category(index, byCategory[index], total),
                            const SizedBox(width: 8),
                            _category(index + 1, byCategory[index + 1], total),
                          ],
                        ),
                        if (index + 2 < expenseCategories.length)
                          const SizedBox(height: 9),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeading('Recent expenses', '${recent.length} records'),
                if (recent.isEmpty) const EmptyStateText('No expenses yet.'),
                for (final expense in recent) ...[
                  _ExpenseCard(expense),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 8),
                FlowButton('Add expense', add),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _spendingChart(double total, List<double> amounts) => LayoutBuilder(
    builder: (context, constraints) {
      final diameter = constraints.constrainWidth(148);
      final ringWidth = diameter * .17;
      return Center(
        child: SizedBox.square(
          dimension: diameter,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    sectionsSpace: 0,
                    centerSpaceRadius: diameter / 2 - ringWidth,
                    pieTouchData: PieTouchData(enabled: false),
                    sections: [
                      if (total == 0)
                        PieChartSectionData(
                          value: 1,
                          color: line,
                          radius: ringWidth,
                          showTitle: false,
                        )
                      else
                        for (var index = 0; index < amounts.length; index++)
                          if (amounts[index] > 0)
                            PieChartSectionData(
                              value: amounts[index],
                              color: colors[index],
                              radius: ringWidth,
                              showTitle: false,
                            ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: diameter * .58,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    money(total),
                    style: const TextStyle(
                      color: navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _category(int index, double amount, double total) => Expanded(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 4, right: 6),
          decoration: BoxDecoration(
            color: colors[index],
            shape: BoxShape.circle,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                expenseCategories[index],
                style: const TextStyle(color: muted, fontSize: 12),
              ),
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    money(amount),
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    percent(amount, total),
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard(this.expense);
  final PlannerRecord expense;

  @override
  Widget build(BuildContext context) => FlowCard(
    padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
    child: Column(
      children: [
        Row(
          children: [
            Icon(recordIcon(expense), color: blue),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${expense.text('category')} · ${shortDate(expense)}',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              money(expense.number('amount')),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: RecordActions(expense, 'expense'),
        ),
      ],
    ),
  );
}

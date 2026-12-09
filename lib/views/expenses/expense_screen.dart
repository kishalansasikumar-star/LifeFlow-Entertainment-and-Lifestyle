import 'package:fl_chart/fl_chart.dart';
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

enum _SpendingPeriod {
  today('Today'),
  thisWeek('This Week'),
  thisMonth('This Month'),
  lastMonth('Last Month'),
  allTime('All Time'),
  custom('Custom Range');

  const _SpendingPeriod(this.label);
  final String label;
}

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen(this.onBack, {super.key});
  final VoidCallback onBack;

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  static const colors = [
    Color(0xFFF59E0B),
    Color(0xFF4F46E5),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF10B981),
    Color(0xFF64748B),
  ];

  _SpendingPeriod period = _SpendingPeriod.thisWeek;
  DateTimeRange? customRange;

  DateTimeRange? _range(DateTime today) {
    final monday = weekStart(today);
    return switch (period) {
      _SpendingPeriod.today => DateTimeRange(start: today, end: today),
      _SpendingPeriod.thisWeek => DateTimeRange(
        start: monday,
        end: dayAfter(monday, 6),
      ),
      _SpendingPeriod.thisMonth => DateTimeRange(
        start: DateTime(today.year, today.month),
        end: DateTime(today.year, today.month + 1, 0),
      ),
      _SpendingPeriod.lastMonth => DateTimeRange(
        start: DateTime(today.year, today.month - 1),
        end: DateTime(today.year, today.month, 0),
      ),
      _SpendingPeriod.allTime => null,
      _SpendingPeriod.custom => customRange,
    };
  }

  Future<void> _selectPeriod(_SpendingPeriod? next) async {
    if (next == null) return;
    if (next == _SpendingPeriod.custom) {
      final today = DateUtils.dateOnly(DateTime.now());
      final range = await showDialog<DateTimeRange>(
        context: context,
        builder: (_) => _CustomRangeDialog(
          customRange ?? DateTimeRange(start: today, end: today),
        ),
      );
      if (!mounted || range == null) return;
      setState(() {
        customRange = range;
        period = next;
      });
      return;
    }
    setState(() => period = next);
  }

  String _rangeLabel(DateTimeRange? range) {
    if (range == null) return 'All dates';
    final fullDate = DateFormat('d MMM yyyy');
    if (range.start == range.end) return fullDate.format(range.start);
    final startFormat = range.start.year == range.end.year
        ? DateFormat('d MMM')
        : fullDate;
    return '${startFormat.format(range.start)} – ${fullDate.format(range.end)}';
  }

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final range = _range(DateUtils.dateOnly(DateTime.now()));
      final firstDate = range == null ? null : dateKey(range.start);
      final lastDate = range == null ? null : dateKey(range.end);
      final expenses =
          model
              .records(RecordType.expense)
              .where(
                (record) =>
                    firstDate == null ||
                    (record.date.compareTo(firstDate) >= 0 &&
                        record.date.compareTo(lastDate!) <= 0),
              )
              .toList()
            ..sort((a, b) {
              final byDate = b.date.compareTo(a.date);
              return byDate == 0 ? b.id.compareTo(a.id) : byDate;
            });
      final byCategory = List<double>.filled(expenseCategories.length, 0);
      for (final expense in expenses) {
        final index = expenseCategories.indexOf(expense.text('category'));
        byCategory[index < 0 ? expenseCategories.length - 1 : index] += expense
            .number('amount');
      }
      final total = byCategory.fold<double>(0, (sum, amount) => sum + amount);
      void add() => openRecordForm(context, RecordType.expense);

      return Column(
        children: [
          ScreenHeading(
            'Lifestyle expenses',
            'Spend with a little more intention.',
            onBack: widget.onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('expenses'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                _periodCard(range),
                const SizedBox(height: 16),
                const SectionHeading('Where it went', ''),
                _spendingChart(total, byCategory),
                const SizedBox(height: 12),
                for (var index = 0; index < byCategory.length; index++)
                  if (byCategory[index] > 0)
                    _category(index, byCategory[index]),
                const SizedBox(height: 16),
                SectionHeading('Expense records', '${expenses.length} records'),
                if (expenses.isEmpty)
                  const EmptyStateText('No expenses for this period.'),
                for (final expense in expenses) ...[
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

  Widget _periodCard(DateTimeRange? range) => FlowCard(
    gradient: flowGradient,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Spending period',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Choose custom date range',
              onPressed: () => _selectPeriod(_SpendingPeriod.custom),
              icon: const Icon(
                Icons.calendar_today_outlined,
                color: lavender,
                size: 17,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: lavender.withValues(alpha: .5)),
            borderRadius: BorderRadius.circular(24),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<_SpendingPeriod>(
              value: period,
              isExpanded: true,
              dropdownColor: navy,
              iconEnabledColor: lavender,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Inter',
                fontSize: 14,
              ),
              onChanged: _selectPeriod,
              items: [
                for (final option in _SpendingPeriod.values)
                  DropdownMenuItem(value: option, child: Text(option.label)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _rangeLabel(range),
          style: const TextStyle(color: lavender, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _spendingChart(double total, List<double> amounts) => LayoutBuilder(
    builder: (context, constraints) {
      final diameter = constraints.loosen().constrainWidth(180);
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
                            _spendingSegment(
                              index,
                              amounts[index],
                              total,
                              ringWidth,
                            ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: diameter * .58,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Total spending',
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                      Text(
                        money(total),
                        style: const TextStyle(
                          color: navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  PieChartSectionData _spendingSegment(
    int index,
    double amount,
    double total,
    double ringWidth,
  ) {
    final color = colors[index];
    final share = fraction(amount, total);
    return PieChartSectionData(
      value: amount,
      color: color,
      radius: ringWidth,
      showTitle: true,
      title: share < .005 ? '<1%' : percent(amount, total),
      titleStyle: TextStyle(
        fontFamily: 'Inter',
        color: color.computeLuminance() > .179 ? ink : Colors.white,
        fontSize: share < .08 ? 8 : 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _category(int index, double amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: colors[index],
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            expenseCategories[index],
            style: const TextStyle(color: ink),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            money(amount),
            textAlign: TextAlign.end,
            style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _CustomRangeDialog extends StatefulWidget {
  const _CustomRangeDialog(this.initial);
  final DateTimeRange initial;

  @override
  State<_CustomRangeDialog> createState() => _CustomRangeDialogState();
}

class _CustomRangeDialogState extends State<_CustomRangeDialog> {
  final formKey = GlobalKey<FormState>();
  final format = DateFormat('dd/MM/yyyy');
  late String start = format.format(widget.initial.start);
  late String end = format.format(widget.initial.end);

  DateTime? _parse(String value) {
    final input = value.trim();
    final date = format.tryParseStrict(input);
    if (date == null ||
        format.format(date) != input ||
        date.year < 1900 ||
        date.year > 2200) {
      return null;
    }
    return date;
  }

  String? _validateDate(String value) =>
      _parse(value) == null ? 'Enter a valid date (DD/MM/YYYY).' : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Custom Date Range'),
    scrollable: true,
    content: Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            initialValue: start,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'Start Date',
              hintText: 'DD/MM/YYYY',
            ),
            onChanged: (value) => start = value,
            validator: (_) => _validateDate(start),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: end,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'End Date',
              hintText: 'DD/MM/YYYY',
            ),
            onChanged: (value) => end = value,
            validator: (_) {
              final error = _validateDate(end);
              if (error != null) return error;
              final startDate = _parse(start);
              if (startDate != null && _parse(end)!.isBefore(startDate)) {
                return 'End date must be on or after the start date.';
              }
              return null;
            },
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (!formKey.currentState!.validate()) return;
          Navigator.pop(
            context,
            DateTimeRange(start: _parse(start)!, end: _parse(end)!),
          );
        },
        child: const Text('Save'),
      ),
    ],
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

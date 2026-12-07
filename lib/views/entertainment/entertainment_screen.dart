import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/planner_record.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../viewmodels/planner_viewmodel.dart';
import '../../widgets/common/design.dart';
import '../../widgets/common/record_form.dart';

class EntertainmentScreen extends StatefulWidget {
  const EntertainmentScreen(this.onBack, {super.key});
  final VoidCallback onBack;
  @override
  State<EntertainmentScreen> createState() => _EntertainmentScreenState();
}

class _EntertainmentScreenState extends State<EntertainmentScreen> {
  String? category;

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final records =
          model
              .records(RecordType.entertainment)
              .where(
                (item) => category == null || item.text('category') == category,
              )
              .toList()
            ..sort(
              (a, b) => '${a.date}${a.text('start')}'.compareTo(
                '${b.date}${b.text('start')}',
              ),
            );
      final upcoming = records.where((item) => !item.completed).toList();
      final completed = records
          .where((item) => item.completed)
          .toList()
          .reversed;
      void add() => openRecordForm(context, RecordType.entertainment);
      return Column(
        children: [
          ScreenHeading(
            'Entertainment',
            'Make time for what you love.',
            onBack: widget.onBack,
            onAdd: add,
          ),
          Expanded(
            child: ScreenContent(
              key: const PageStorageKey('entertainment'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                Row(
                  children: [
                    for (
                      var index = 0;
                      index < entertainmentCategories.length;
                      index++
                    )
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: index == 3 ? 0 : 7),
                          child: InkWell(
                            onTap: () => setState(
                              () => category =
                                  category == entertainmentCategories[index]
                                  ? null
                                  : entertainmentCategories[index],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            child: Ink(
                              height: 64,
                              decoration: BoxDecoration(
                                color:
                                    category == entertainmentCategories[index]
                                    ? tinted
                                    : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(entertainmentIcons[index], color: blue),
                                  const SizedBox(height: 6),
                                  Text(
                                    entertainmentCategories[index],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 17),
                SectionHeading('Upcoming', '${upcoming.length} plans'),
                if (upcoming.isEmpty)
                  const EmptyStateText('No upcoming plans.'),
                for (var index = 0; index < upcoming.length; index++) ...[
                  _PlanCard(upcoming[index], index == 0),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 7),
                SectionHeading('Completed', '${completed.length} plans'),
                if (completed.isEmpty)
                  const EmptyStateText('No completed plans yet.'),
                for (final record in completed) ...[
                  FlowCard(
                    onTap: () => openRecordForm(
                      context,
                      RecordType.entertainment,
                      record: record,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: blue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              flowTitle(record.title),
                              smallText(
                                '${shortDate(record)} · ${record.text('category')}',
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete plan',
                          color: danger,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => confirmRecordDelete(context, record),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 14),
                FlowButton('Add entertainment plan', add),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => setState(() => category = null),
                  child: const Text('Show all categories'),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.record, this.highlight);
  final PlannerRecord record;
  final bool highlight;

  @override
  Widget build(BuildContext context) => FlowCard(
    color: highlight ? tinted : Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(recordIcon(record), color: blue, size: 27),
            const SizedBox(width: 9),
            Expanded(child: flowTitle(record.title)),
          ],
        ),
        const SizedBox(height: 12),
        const StatusBadge('Upcoming'),
        const SizedBox(height: 10),
        Text(
          '${shortDate(record)} · ${timeRange(record)}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        if (record.text('notes').isNotEmpty) ...[
          const SizedBox(height: 10),
          smallText(record.text('notes')),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                record.text('category'),
                style: const TextStyle(color: navy, fontSize: 12),
              ),
            ),
            RecordActions(record, 'plan'),
          ],
        ),
      ],
    ),
  );
}

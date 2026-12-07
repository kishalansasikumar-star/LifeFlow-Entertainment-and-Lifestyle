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
  final searchController = TextEditingController();
  String searchQuery = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void updateSearch(String value) {
    setState(() => searchQuery = value);
  }

  @override
  Widget build(BuildContext context) => Consumer<PlannerViewModel>(
    builder: (context, model, _) {
      final query = searchQuery.trim().toLowerCase();
      final allPlans = model.records(RecordType.entertainment);
      final completedCount = allPlans.where((plan) => plan.completed).length;
      final currentMinute = DateTime.now().toIso8601String().substring(0, 16);
      final records = allPlans.where((plan) {
        final planCategory = plan.text('category');
        return (category == null || planCategory == category) &&
            (plan.title.toLowerCase().contains(query) ||
                planCategory.toLowerCase().contains(query));
      }).toList()..sort((a, b) => _scheduleKey(a).compareTo(_scheduleKey(b)));
      final incomplete = records.where((plan) => !plan.completed).toList();
      bool isOverdue(PlannerRecord plan) =>
          _scheduleKey(plan).compareTo(currentMinute) < 0;
      final upcoming = [
        ...incomplete.where((plan) => !isOverdue(plan)),
        ...incomplete.reversed.where(isOverdue),
      ];
      final completed = records.reversed
          .where((plan) => plan.completed)
          .toList();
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
                TextField(
                  controller: searchController,
                  onChanged: updateSearch,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Search plans',
                    prefixIcon: const Icon(Icons.search, color: navy),
                    suffixIcon: searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              searchController.clear();
                              updateSearch('');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                _EntertainmentOverview(allPlans.length, completedCount),
                const SizedBox(height: 12),
                const Text(
                  'Categories',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: _CategoryButton(
                        'All',
                        Icons.dashboard_outlined,
                        category == null,
                        () => setState(() => category = null),
                      ),
                    ),
                    for (final (index, label)
                        in entertainmentCategories.indexed) ...[
                      const SizedBox(width: 4),
                      Expanded(
                        child: _CategoryButton(
                          label,
                          entertainmentIcons[index],
                          category == label,
                          () => setState(() => category = label),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                SectionHeading('Upcoming', _planCount(upcoming.length)),
                if (upcoming.isEmpty)
                  EmptyStateText(
                    query.isEmpty
                        ? 'No upcoming plans.'
                        : 'No matching upcoming plans.',
                  ),
                for (final plan in upcoming) ...[
                  _PlanCard(
                    plan,
                    overdue: isOverdue(plan),
                    key: ValueKey(plan.id),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 7),
                SectionHeading('Completed', _planCount(completed.length)),
                if (completed.isEmpty)
                  EmptyStateText(
                    query.isEmpty
                        ? 'No completed plans yet.'
                        : 'No matching completed plans.',
                  ),
                for (final plan in completed) ...[
                  _PlanCard(plan, key: ValueKey(plan.id)),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                FlowButton('Add entertainment plan', add),
              ],
            ),
          ),
        ],
      );
    },
  );
}

String _scheduleKey(PlannerRecord plan) => '${plan.date}T${plan.text('start')}';
String _planCount(int count) => count == 1 ? '1 plan' : '$count plans';

class _EntertainmentOverview extends StatelessWidget {
  const _EntertainmentOverview(this.total, this.completed);
  final int total;
  final int completed;

  @override
  Widget build(BuildContext context) => FlowCard(
    gradient: flowGradient,
    padding: const EdgeInsets.all(12),
    child: Column(
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Entertainment Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.movie_creation_outlined, color: lavender, size: 17),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(child: _count('Total plans', total)),
            const SizedBox(width: 6),
            Expanded(child: _count('Upcoming', total - completed)),
            const SizedBox(width: 6),
            Expanded(child: _count('Completed', completed)),
          ],
        ),
      ],
    ),
  );

  Widget _count(String label, int value) => Container(
    height: 52,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(
          height: 15,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(color: lavender, fontSize: 11),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton(this.label, this.icon, this.selected, this.onTap);
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: Material(
      color: selected ? navy : const Color(0xFFF5F5FA),
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: selected ? lavender : navy),
                const SizedBox(height: 4),
                SizedBox(
                  height: 15,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: selected ? Colors.white : muted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PlanCard extends StatefulWidget {
  const _PlanCard(this.plan, {super.key, this.overdue = false});
  final PlannerRecord plan;
  final bool overdue;

  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  bool saving = false;

  Future<void> _toggle() async {
    final plan = widget.plan;
    final model = context.read<PlannerViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => saving = true);
    try {
      await model.save(RecordType.entertainment, {
        ...plan.toJson(),
        'status': plan.completed ? 'Upcoming' : 'Completed',
      }, id: plan.id);
      if (!model.online && messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Saved on this device. Sync pending.')),
        );
      }
    } catch (_) {
      if (mounted) {
        showFeedback(context, 'Could not update the plan.', error: true);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    const achieved = Color(0xFF087D44);
    return FlowCard(
      onTap: plan.completed
          ? () =>
                openRecordForm(context, RecordType.entertainment, record: plan)
          : null,
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: lavender,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(recordIcon(plan), color: navy, size: 18),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        [
                          plan.text('category'),
                          shortDate(plan),
                          timeRange(plan),
                        ].where((part) => part.isNotEmpty).join(' · '),
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                      if (plan.text('notes').isNotEmpty)
                        Text(
                          plan.text('notes'),
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox.square(
                dimension: 48,
                child: IconButton(
                  tooltip: plan.completed
                      ? 'Mark plan incomplete'
                      : 'Complete plan',
                  onPressed: saving ? null : _toggle,
                  icon: Icon(
                    plan.completed
                        ? Icons.check_circle_outline
                        : Icons.radio_button_unchecked,
                    color: plan.completed ? achieved : muted,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: widget.overdue
                      ? const Text(
                          'Overdue',
                          style: TextStyle(
                            color: danger,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : StatusBadge(plan.completed ? 'Completed' : 'Upcoming'),
                ),
              ),
              RecordActions(plan, 'plan'),
            ],
          ),
        ],
      ),
    );
  }
}

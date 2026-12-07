import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../utils/app_colors.dart';
import '../viewmodels/planner_viewmodel.dart';
import '../widgets/common/design.dart';
import '../widgets/custom/flow_navigation.dart';
import 'calendar/calendar_screen.dart';
import 'daily_planner/daily_planner_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'entertainment/entertainment_screen.dart';
import 'expenses/expense_screen.dart';
import 'goals/goals_screen.dart';
import 'habit_tracker/habit_screen.dart';

class LifeFlowShell extends StatefulWidget {
  const LifeFlowShell({super.key});

  @override
  State<LifeFlowShell> createState() => _LifeFlowShellState();
}

class _LifeFlowShellState extends State<LifeFlowShell> {
  int selected = 0;
  int entertainmentVisit = 0;
  void select(int index) => setState(() => selected = index);

  void openAllEntertainment() => setState(() {
    entertainmentVisit++;
    selected = 2;
  });

  void goHome() => select(0);

  Future<void> backFromDashboard() async {
    final popped = await Navigator.of(context).maybePop();
    if (!popped && mounted) await SystemNavigator.pop();
  }

  Future<void> openHomeShortcut({required bool goals}) async {
    final model = Provider.of<PlannerViewModel>(context, listen: false);
    final index = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (routeContext) => ChangeNotifierProvider.value(
          value: model,
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: goals
                  ? GoalsScreen(() => Navigator.pop(routeContext))
                  : CalendarScreen(() => Navigator.pop(routeContext)),
            ),
            bottomNavigationBar: FlowNavigation(
              0,
              (index) => Navigator.pop(routeContext, index),
            ),
          ),
        ),
      ),
    );
    if (index != null && mounted) select(index);
  }

  Future<void> openSync() async {
    final model = Provider.of<PlannerViewModel>(context, listen: false);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: navy.withValues(alpha: .34),
      isScrollControlled: true,
      builder: (sheetContext) =>
          ChangeNotifierProvider.value(value: model, child: const _SyncSheet()),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: IndexedStack(
        index: selected,
        children: [
          DashboardScreen(
            openTab: select,
            openEntertainment: openAllEntertainment,
            onBack: backFromDashboard,
            openGoals: () => openHomeShortcut(goals: true),
            openCalendar: () => openHomeShortcut(goals: false),
            openSync: openSync,
          ),
          DailyPlannerScreen(goHome),
          EntertainmentScreen(goHome, key: ValueKey(entertainmentVisit)),
          HabitScreen(goHome),
          ExpenseScreen(goHome),
        ],
      ),
    ),
    bottomNavigationBar: FlowNavigation(selected, select),
  );
}

class _SyncSheet extends StatelessWidget {
  const _SyncSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Consumer<PlannerViewModel>(
      builder: (context, model, _) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Connection & sync',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            smallText('SQLite local storage · Firestore synchronisation'),
            const SizedBox(height: 16),
            FlowCard(
              color: lavender,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  flowTitle(
                    model.syncing
                        ? 'Synchronising…'
                        : !model.online
                        ? 'Offline'
                        : model.syncError != null
                        ? 'Could not synchronise'
                        : model.pendingCount > 0
                        ? 'Changes waiting to sync'
                        : 'All changes are up to date',
                  ),
                  const SizedBox(height: 8),
                  smallText('${model.pendingCount} pending changes'),
                  if (model.syncError != null) ...[
                    const SizedBox(height: 6),
                    smallText(model.syncError!),
                  ],
                  if (!model.online) ...[
                    const SizedBox(height: 6),
                    smallText(
                      'Changes are saved locally and will sync when connected.',
                    ),
                  ],
                  if (model.syncing) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            FlowButton(
              'Reconnect and sync',
              model.syncing ? null : model.reconnect,
            ),
            const SizedBox(height: 10),
            FlowButton('Done', () => Navigator.pop(context), secondary: true),
          ],
        ),
      ),
    ),
  );
}

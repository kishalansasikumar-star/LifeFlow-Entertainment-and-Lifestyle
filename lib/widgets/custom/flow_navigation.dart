// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

class FlowNavigation extends StatelessWidget {
  const FlowNavigation(this.selected, this.onSelect, {super.key});
  final int selected;
  final ValueChanged<int> onSelect;

  static const labels = [
    'Home',
    'Daily Planner',
    'Entertainment',
    'Habit',
    'Expenses',
  ];
  static const icons = [
    Icons.home_outlined,
    Icons.event_available_outlined,
    Icons.movie_creation_outlined,
    Icons.check_circle_outline,
    Icons.account_balance_wallet_outlined,
  ];
  static const widths = [55, 88, 102, 52, 73];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
        child: Row(
          children: [
            for (var index = 0; index < labels.length; index++)
              Expanded(
                flex: widths[index],
                child: Semantics(
                  selected: index == selected,
                  button: true,
                  child: Material(
                    color: index == selected ? lavender : Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      onTap: () => onSelect(index),
                      borderRadius: BorderRadius.circular(13),
                      child: SizedBox(
                        height: 56,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icons[index],
                              size: 22,
                              color: index == selected ? blue : muted,
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  labels[index],
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: index == selected ? navy : muted,
                                    fontSize: 12,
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
              ),
          ],
        ),
      ),
    ),
  );
}

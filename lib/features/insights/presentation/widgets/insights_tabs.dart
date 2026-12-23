import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// Moves between the four insight views without stacking screens.
class InsightsTabs extends StatelessWidget implements PreferredSizeWidget {
  const InsightsTabs({super.key, required this.selected});
  final int selected;

  static const _routes = [
    AppRouter.insightsMoodTrend,
    AppRouter.insightsTriggers,
    AppRouter.insightsSleepMood,
    AppRouter.insightsActivityMood,
  ];

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
    child: WellnessSegments(
      labels: const ['Mood', 'Triggers', 'Sleep', 'Activity'],
      selected: selected,
      keyPrefix: 'insights-tab',
      onSelected: (index) {
        if (index != selected) context.pushReplacement(_routes[index]);
      },
    ),
  );
}

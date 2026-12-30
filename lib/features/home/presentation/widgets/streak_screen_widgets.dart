import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/models/streak_progress.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/streak_fire.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// This month, with the check-in days joined and rest days frozen.
class StreakCalendar extends StatelessWidget {
  const StreakCalendar({super.key, required this.progress});
  final StreakProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.parse(progress.localDate);
    final first = DateTime.utc(today.year, today.month);
    final length = DateTime.utc(today.year, today.month + 1, 0).day;
    final lead = first.weekday % 7; // Sunday first
    final dark = theme.brightness == Brightness.dark;
    final band = dark ? const Color(0xFF3A2410) : const Color(0xFFFFE4C7);

    bool inStreak(int day) {
      if (day < 1 || day > length) return false;
      final date = streakDate(DateTime.utc(today.year, today.month, day));
      return progress.completedDates.contains(date) ||
          progress.protectedDates.contains(date);
    }

    Widget cell(int day) {
      final date = streakDate(DateTime.utc(today.year, today.month, day));
      final done = progress.completedDates.contains(date);
      final rested = !done && progress.protectedDates.contains(date);
      final isToday = day == today.day;
      final column = (lead + day - 1) % 7;
      final label = done
          ? progress.pendingDates.contains(date)
                ? 'Check-in waiting to sync'
                : 'Check-in saved'
          : rested
          ? 'Rest day used'
          : isToday
          ? 'Still time to check in'
          : day > today.day
          ? 'Still to come'
          : 'No check-in';
      return Semantics(
        label: '$date · $label',
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: done || rested ? band : null,
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(column == 0 || !inStreak(day - 1) ? 18 : 0),
              right: Radius.circular(
                column == 6 || !inStreak(day + 1) ? 18 : 0,
              ),
            ),
          ),
          child: Center(
            child: rested
                ? const FrozenFire(size: 30)
                : Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isToday && done ? const Color(0xFFE8620A) : null,
                      border: isToday && !done
                          ? Border.all(color: const Color(0xFFE8620A), width: 2)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$day',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: done ? FontWeight.w700 : null,
                          color: isToday && done
                              ? Colors.white
                              : done
                              ? theme.colorScheme.onSurface
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      );
    }

    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DateFormat.yMMMM().format(first),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final letter in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Expanded(
                  child: ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(letter, style: theme.textTheme.labelSmall),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var week = 0; week * 7 < lead + length; week++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: SizedBox(
                height: 34,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < 7; column++)
                      Expanded(
                        child: switch (week * 7 + column - lead + 1) {
                          final day when day >= 1 && day <= length => cell(day),
                          _ => const SizedBox.shrink(),
                        },
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The two rest day slots and the way to the next one.
class RestDaysCard extends StatelessWidget {
  const RestDaysCard({super.key, required this.progress});
  final StreakProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.cozyColors.wellness;
    final saved = progress.restDays, run = progress.earningProgress;
    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$saved of 2 rest days saved',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              for (var i = 0; i < 2; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ExcludeSemantics(
                    child: FrozenFire(size: 36, filled: i < saved),
                  ),
                ),
            ],
          ),
          SizedBox(height: t.small),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 10,
              color: const Color(0xFF4BB4E6),
              backgroundColor: theme.colorScheme.primary.withValues(alpha: .12),
              value: run / 7,
              semanticsLabel: 'Progress toward your next rest day',
            ),
          ),
          SizedBox(height: t.small),
          Text('$run of 7 check-in days toward your next rest day'),
          SizedBox(height: t.tight),
          Text(
            'A rest day is used automatically when you miss a day.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The next streak trophy the server awards: 3, 7 or 30 days.
class NextTrophyCard extends StatelessWidget {
  const NextTrophyCard({super.key, required this.days});
  final int days;

  @override
  Widget build(BuildContext context) {
    final target = days < 3
        ? 3
        : days < 7
        ? 7
        : days < 30
        ? 30
        : null;
    if (target == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final left = target - days;
    return WellnessPanel(
      child: Row(
        children: [
          const Icon(Icons.emoji_events_outlined, color: Color(0xFFE3A008)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next: $target days of checking in',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    color: const Color(0xFFE3A008),
                    backgroundColor: theme.colorScheme.outlineVariant,
                    value: days / target,
                    semanticsLabel: 'Progress toward your next trophy',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$left ${left == 1 ? 'day' : 'days'} to go',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The rest day the user has not been told about yet, if any.
/// Only a recent, server-confirmed one that kept a streak alive counts.
Future<String?> unseenRestDay(StreakProgress progress) async {
  if (progress.estimated ||
      progress.clockChanged ||
      progress.currentDays == 0 ||
      progress.protectedDates.isEmpty) {
    return null;
  }
  final latest = (progress.protectedDates.toList()..sort()).last;
  final age = DateTime.parse(
    progress.localDate,
  ).difference(DateTime.parse(latest)).inDays;
  if (age > 7) return null;
  final prefs = await SharedPreferences.getInstance();
  final key = 'streak_rest_seen_${progress.accountId ?? 'device'}';
  final seen = prefs.getString(key);
  if (seen != null && seen.compareTo(latest) >= 0) return null;
  await prefs.setString(key, latest);
  return latest;
}

/// Tells the user a rest day kept their streak, with the ice breaking.
Future<void> showStreakSafe(
  BuildContext context, {
  required String date,
  required bool checkedToday,
  required VoidCallback onCheckIn,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (sheet) {
    final theme = Theme.of(sheet);
    final weekday = DateFormat.EEEE().format(DateTime.parse(date));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: IceBreakFire(size: 150)),
          const SizedBox(height: 20),
          Text(
            'Your streak is safe',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'A rest day covered $weekday, so your streak is still here.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          if (!checkedToday)
            FilledButton(
              onPressed: () {
                Navigator.of(sheet).pop();
                onCheckIn();
              },
              child: const Text('Check in today'),
            ),
          TextButton(
            onPressed: () => Navigator.of(sheet).pop(),
            child: Text(checkedToday ? 'Continue' : 'Not now'),
          ),
        ],
      ),
    );
  },
);

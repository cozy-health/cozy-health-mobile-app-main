import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/mood_entry.dart';
import '../../../../core/models/streak_progress.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/mood_artwork.dart';
import '../../../../core/widgets/wellness_panel.dart';

class HomeDesignCard extends StatelessWidget {
  const HomeDesignCard({super.key, required this.child, this.color});
  final Widget child;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), t = context.cozyColors.wellness;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(t.gap),
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(t.radius),
        border: Border.all(
          color: MediaQuery.highContrastOf(context)
              ? theme.colorScheme.onSurface
              : theme.colorScheme.outlineVariant,
          width: MediaQuery.highContrastOf(context) ? 2 : 1,
        ),
      ),
      child: child,
    );
  }
}

class HomeRhythmCard extends StatelessWidget {
  const HomeRhythmCard({
    super.key,
    required this.entries,
    required this.streak,
    required this.hasMoodToday,
    required this.onStreak,
    this.now,
    this.progress,
  });
  final List<MoodEntry> entries;
  final int streak;
  final bool hasMoodToday;
  final VoidCallback onStreak;
  final DateTime? now;
  final StreakProgress? progress;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), t = context.cozyColors.wellness;
    final current = progress == null
        ? (now ?? DateTime.now()).toLocal()
        : DateTime.parse(progress!.localDate);
    final today = progress == null
        ? DateTime(current.year, current.month, current.day)
        : DateTime.utc(current.year, current.month, current.day);
    final recordedToday =
        progress?.todayCompleted ??
        (hasMoodToday ||
            entries.any((entry) {
              final date = entry.createdAt.toLocal();
              return date.year == today.year &&
                  date.month == today.month &&
                  date.day == today.day;
            }));
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final action = wellnessAccentInk(context);
    final days =
        progress?.week ??
        [
          for (var i = 6; i >= 0; i--)
            DateTime(today.year, today.month, today.day - i),
        ];
    return HomeDesignCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Builder(
            builder: (context) {
              final streakLink = AppPressable(
                label: '$streak day streak. View streak',
                onPressed: onStreak,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: t.section,
                      backgroundColor: t.warmPlate(
                        theme.brightness == Brightness.dark,
                      ),
                      child: Icon(
                        Icons.local_fire_department_rounded,
                        color: context.cozyColors.triggerMed,
                        size: t.section,
                      ),
                    ),
                    SizedBox(width: t.small),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$streak day streak',
                            style: TextStyle(
                              fontSize: t.streakTitle,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          Text(
                            'Last 7 days',
                            style: TextStyle(
                              fontSize: t.tabCaption,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
              final logLink = AppPressable(
                label: 'Mood log',
                onPressed: () => context.push(AppRouter.moodHistory),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: t.touch),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Mood log',
                        style: TextStyle(
                          fontSize: t.label,
                          fontWeight: FontWeight.w600,
                          color: action,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: t.sectionTitle,
                        color: action,
                      ),
                    ],
                  ),
                ),
              );
              if (MediaQuery.textScalerOf(context).scale(t.label) > 20 ||
                  MediaQuery.sizeOf(context).width < 350) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [streakLink, logLink],
                );
              }
              return Row(
                children: [
                  Expanded(child: streakLink),
                  logLink,
                ],
              );
            },
          ),
          if (progress?.estimated == true)
            const Text('Saved on this device. Waiting to confirm progress.'),
          SizedBox(height: t.gap),
          LayoutBuilder(
            builder: (context, box) {
              final large =
                  MediaQuery.textScalerOf(context).scale(t.label) > 20;
              final columns = large ? 4 : 7;
              final width =
                  (box.maxWidth - (columns - 1) * t.small / 2) / columns;
              return Wrap(
                spacing: t.small / 2,
                runSpacing: t.small,
                children: [
                  for (final day in days)
                    Builder(
                      builder: (context) {
                        final matches =
                            entries.where((entry) {
                              if (progress != null &&
                                  !progress!.completedDates.contains(
                                    streakDate(day),
                                  )) {
                                return false;
                              }
                              final originalDate =
                                  progress?.creditedSources[entry.id];
                              final date =
                                  (originalDate == null
                                      ? progress?.dayAt(entry.createdAt)
                                      : DateTime.parse(originalDate)) ??
                                  entry.createdAt.toLocal();
                              return date.year == day.year &&
                                  date.month == day.month &&
                                  date.day == day.day;
                            }).toList()..sort(
                              (a, b) => b.createdAt.compareTo(a.createdAt),
                            );
                        final latest = matches.firstOrNull;
                        final saved =
                            latest != null || day == today && recordedToday;
                        final isToday = day == today;
                        final dateLabel = streakDate(day);
                        final rested =
                            progress?.protectedDates.contains(dateLabel) ??
                            false;
                        final pending =
                            progress?.pendingDates.contains(dateLabel) ?? false;
                        final completed =
                            saved ||
                            (progress?.completedDates.contains(dateLabel) ??
                                false);
                        final status = pending
                            ? 'check-in waiting to sync'
                            : rested
                            ? 'rest day used'
                            : latest?.displayFeeling ??
                                  (completed ? 'check-in saved' : 'no entry');
                        // Older entries stored a feeling instead of the category slug.
                        final mood = switch (latest?.mood
                            .trim()
                            .toLowerCase()) {
                          'calm' || 'okay' || 'neutral' => 'good',
                          'anxious' => 'upset',
                          final value => value,
                        };
                        return SizedBox(
                          width: width,
                          child: Semantics(
                            excludeSemantics: true,
                            key: ValueKey(
                              'rhythm-day-${day.toIso8601String()}',
                            ),
                            label:
                                '${weekdays[day.weekday - 1]}, ${day.day}/${day.month}, $status${isToday ? ', today' : ''}',
                            child: Column(
                              children: [
                                Text(
                                  isToday ? 'Today' : weekdays[day.weekday - 1],
                                  style: TextStyle(
                                    fontSize: t.contentGap,
                                    fontWeight: isToday
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: isToday
                                        ? action
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                SizedBox(height: t.small),
                                Container(
                                  width: t.dayWidth,
                                  height: t.dayHeight,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: t.dayColor(
                                      mood,
                                      theme.brightness == Brightness.dark,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      t.dayWidth / 2,
                                    ),
                                    border: Border.all(
                                      width: 2,
                                      color: isToday
                                          ? action
                                          : MediaQuery.highContrastOf(context)
                                          ? theme.colorScheme.outline
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child:
                                      mood != null &&
                                          MoodArtwork.assetFor(mood) != null
                                      ? MoodArtwork(mood: mood, size: t.dayFace)
                                      : rested
                                      ? Icon(
                                          Icons.nightlight_outlined,
                                          color: action,
                                          size: t.section,
                                        )
                                      : completed
                                      ? Icon(
                                          Icons.circle,
                                          color: action,
                                          size: t.small,
                                        )
                                      : const Text('—'),
                                ),
                                SizedBox(height: t.small),
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: t.tabCaption,
                                    fontWeight: FontWeight.w500,
                                    color: isToday ? action : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class HomeFeatureCards extends StatelessWidget {
  const HomeFeatureCards({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), t = context.cozyColors.wellness;
    final action = wellnessAccentInk(context);
    Widget card(bool journal) => AppPressable(
      label: journal
          ? 'Your journal. Start journaling'
          : 'Well-being check. Take a quiz',
      onPressed: () =>
          context.push(journal ? AppRouter.journal : AppRouter.quizSelection),
      child: HomeDesignCard(
        child: Row(
          children: [
            Container(
              width: t.illustrationSize,
              height: t.illustrationSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(t.buttonRadius),
                color: journal
                    ? t.tabFill(theme.brightness == Brightness.dark)
                    : t.warmPlate(theme.brightness == Brightness.dark),
              ),
              padding: EdgeInsets.all(
                (t.illustrationSize - t.featureImage) / 2,
              ),
              child: journal
                  ? SvgPicture.asset(
                      'assets/svg/journaling.svg',
                      excludeFromSemantics: true,
                    )
                  : Image.asset(
                      'assets/png/emotional_wellbeing.png',
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
            ),
            SizedBox(width: t.contentGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    journal ? 'Your journal' : 'Well-being check',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: t.tight),
                  Text(
                    journal
                        ? 'Write or record what’s on your mind.'
                        : 'A quick self-assessment at your own pace.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  SizedBox(height: t.tight),
                  Text(
                    journal ? 'Start journaling →' : 'Take a quiz →',
                    style: TextStyle(
                      color: action,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      children: [
        card(true),
        SizedBox(height: t.contentGap),
        card(false),
      ],
    );
  }
}

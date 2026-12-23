import 'package:google_fonts/google_fonts.dart';
import '../widgets/insights_frame.dart';
import '../../../../core/data/mood_recording_catalog.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../widgets/insights_feed.dart';

class TriggersAnalysisScreen extends StatefulWidget {
  const TriggersAnalysisScreen({super.key});
  @override
  State<TriggersAnalysisScreen> createState() => _TriggersAnalysisScreenState();
}

class _TriggersAnalysisScreenState extends State<TriggersAnalysisScreen> {
  final _feed = InsightsFeed();
  void _refresh() {
    if (mounted) setState(() {});
  }

  int _days = 30;

  void _setDays(int days) {
    setState(() {
      _days = days;
      _feed.triggers = null;
    });
    _feed.load(trigger: true, days: days);
  }

  @override
  void initState() {
    super.initState();
    _feed.addListener(_refresh);
    _feed.load(trigger: true, days: _days);
  }

  @override
  void dispose() {
    _feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _feed.triggers ?? [];
    return InsightsFrame(
      selected: 1,
      days: _days,
      onDays: _setDays,
      children: [
        Text(
          'What\'s been affecting your mood?',
          style: GoogleFonts.outfit(
            textStyle: Theme.of(context).textTheme.titleMedium,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        InsightsStatus(
          onRetry: () => _feed.load(trigger: true, days: _days),
          failureCount: _feed.failures,
          loading: _feed.loading && _feed.triggers == null,
          failed: _feed.failed,
          empty: rows.isEmpty,
        ),
        if (rows.isNotEmpty)
          InsightCardBox(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final (index, row) in rows.indexed) ...[
                  if (index > 0) const SizedBox(height: 14),
                  _buildTriggerRow(
                    context,
                    title: row['name'] as String,
                    frequency: (row['count'] as num).toInt(),
                    maxFrequency: (rows.first['count'] as num).toInt(),
                    avgMood: (row['avg_intensity'] as num).toDouble(),
                    barColor: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
        Text(
          'These aren\'t causes. Just patterns worth noticing.',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTriggerRow(
    BuildContext context, {
    required String title,
    required int frequency,
    required int maxFrequency,
    required double avgMood,
    required Color barColor,
  }) {
    return TweenAnimationBuilder<double>(
      duration: motionDuration(context, const Duration(milliseconds: 800)),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0.0, end: frequency / maxFrequency),
      builder: (context, progress, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.outfit(
                      textStyle: AppTextStyles.body1.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${frequency}x',
                  style: AppTextStyles.body2.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textMutedDark
                        : AppColors.textMutedLight,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: constraints.maxWidth * progress,
                    height: 8,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 6),
            Text(
              'Average intensity: ${moodAverageToDisplay(avgMood).toStringAsFixed(1)} / 5',
              style: AppTextStyles.body2.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        );
      },
    );
  }
}

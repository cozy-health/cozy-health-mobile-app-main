import 'package:intl/intl.dart';
import '../widgets/insights_frame.dart';
import '../../../../core/data/mood_recording_catalog.dart';
import '../widgets/chart_date_axis.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/chart_container.dart';
import '../widgets/local_insights.dart';

class ActivityMoodScreen extends StatefulWidget {
  const ActivityMoodScreen({super.key});

  @override
  State<ActivityMoodScreen> createState() => _ActivityMoodScreenState();
}

class _ActivityMoodScreenState extends State<ActivityMoodScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _entranceStarted = false;
  int _days = 7;
  List<Map<String, dynamic>> get _daily => LocalInsights.daily(days: _days);
  late Animation<double> _chartAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _chartAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (shouldReduceMotion(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_entranceStarted) {
      _controller.forward();
    }
    _entranceStarted = true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InsightsFrame(
      selected: 3,
      days: _days,
      onDays: (days) => setState(() => _days = days),
      children: [
        if (LocalInsights.moods(days: _days).length < 3)
          const Text('Log 3 moods to see trends'),
        if (_daily.isNotEmpty) ...[
          ChartContainer(
            title: 'Activity & Mood Correlation',
            accessibleLabel:
                'Chart showing correlation between journaling activity and mood over $_days days',
            tableColumns: const [
              DataColumn(label: Text('Day')),
              DataColumn(label: Text('Activity')),
              DataColumn(label: Text('Mood')),
            ],
            tableRows: _daily
                .asMap()
                .entries
                .map(
                  (entry) => DataRow(
                    cells: [
                      DataCell(Text(entry.value['day'] as String)),
                      DataCell(
                        Text(
                          LocalInsights.activity(
                            _daily,
                          )[entry.key].toInt().toString(),
                        ),
                      ),
                      DataCell(
                        Text(
                          moodAverageToDisplay(
                            entry.value['avg_intensity'] as num,
                          ).toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
            legend: const InsightLegend(dashed: 'Activity'),
            chart: AnimatedBuilder(
              animation: _chartAnimation,
              builder: (context, child) {
                return _buildDualLineChart();
              },
            ),
          ),
          const SizedBox(height: 12),
          InsightNote(
            lines: [
              LocalInsights.activityComparison(),
              'You journaled ${LocalInsights.journals().length} times in the last 7 days.',
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDualLineChart() {
    return Column(
      children: [
        Expanded(
          child: ChartScale(
            child: CustomPaint(
              size: const Size(double.infinity, double.infinity),
              painter: _DualLineChartPainter(
                surface: Theme.of(context).colorScheme.surface,
                moodData: _daily
                    .map((row) => (row['avg_intensity'] as num).toDouble())
                    .toList(),
                activityData: LocalInsights.activity(_daily),
                animationValue: _chartAnimation.value,
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
        ChartDateAxis(
          days: _daily
              .map(
                (row) => DateFormat(
                  'd MMM',
                ).format(DateTime.parse(row['day'] as String)),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _DualLineChartPainter extends CustomPainter {
  final List<double> moodData;
  final List<double> activityData;
  final double animationValue;
  final Color surface;

  _DualLineChartPainter({
    required this.surface,
    required this.moodData,
    required this.activityData,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (moodData.isEmpty || activityData.isEmpty) return;

    final double maxData = 10;
    final double pointWidth =
        size.width / (moodData.length > 1 ? moodData.length - 1 : 1);

    // Grid
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.5)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (int i = 1; i < 5; i++) {
      final y = size.height * (i / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    _drawActivityLine(canvas, size, maxData, pointWidth);
    _drawMoodLine(canvas, size, maxData, pointWidth);
  }

  void _drawActivityLine(
    Canvas canvas,
    Size size,
    double maxData,
    double pointWidth,
  ) {
    final path = Path();
    path.moveTo(0, size.height - (activityData[0] / maxData) * size.height);

    for (int i = 1; i < activityData.length; i++) {
      final x = i * pointWidth;
      final y = size.height - (activityData[i] / maxData) * size.height;

      final currentProgress = (i) / (activityData.length - 1);
      if (currentProgress <= animationValue) {
        path.lineTo(x, y);
      } else {
        final prevProgress = (i - 1) / (activityData.length - 1);
        final segmentProgress =
            (animationValue - prevProgress) / (currentProgress - prevProgress);
        final prevX = (i - 1) * pointWidth;
        final prevY =
            size.height - (activityData[i - 1] / maxData) * size.height;
        path.lineTo(
          prevX + (x - prevX) * segmentProgress,
          prevY + (y - prevY) * segmentProgress,
        );
        break;
      }
    }

    // Dashed path
    final dashPath = Path();
    double dashWidth = 5.0;
    double dashSpace = 5.0;
    double distance = 0.0;

    for (final pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + dashWidth),
          Offset.zero,
        );
        distance += dashWidth + dashSpace;
      }
      distance = 0.0;
    }

    final activityPaint = Paint()
      ..color = AppColors.textSubtleLight
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(dashPath, activityPaint);
  }

  void _drawMoodLine(
    Canvas canvas,
    Size size,
    double maxData,
    double pointWidth,
  ) {
    final path = Path();
    path.moveTo(0, size.height - (moodData[0] / maxData) * size.height);

    for (int i = 1; i < moodData.length; i++) {
      final x = i * pointWidth;
      final y = size.height - (moodData[i] / maxData) * size.height;

      final currentProgress = (i) / (moodData.length - 1);
      if (currentProgress <= animationValue) {
        path.lineTo(x, y);
      } else {
        final prevProgress = (i - 1) / (moodData.length - 1);
        final segmentProgress =
            (animationValue - prevProgress) / (currentProgress - prevProgress);
        final prevX = (i - 1) * pointWidth;
        final prevY = size.height - (moodData[i - 1] / maxData) * size.height;
        path.lineTo(
          prevX + (x - prevX) * segmentProgress,
          prevY + (y - prevY) * segmentProgress,
        );
        break;
      }
    }

    final moodPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, moodPaint);
    paintChartDots(
      canvas,
      size,
      moodData,
      maxData,
      line: AppColors.primary,
      fill: surface,
      progress: animationValue,
    );
  }

  @override
  bool shouldRepaint(covariant _DualLineChartPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.moodData != moodData ||
        oldDelegate.activityData != activityData;
  }
}

import '../widgets/chart_date_axis.dart';
import '../widgets/insights_frame.dart';
import '../../../../core/data/mood_recording_catalog.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../widgets/chart_container.dart';
import '../widgets/insights_feed.dart';

class SleepMoodScreen extends StatefulWidget {
  const SleepMoodScreen({super.key});

  @override
  State<SleepMoodScreen> createState() => _SleepMoodScreenState();
}

class _SleepMoodScreenState extends State<SleepMoodScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _entranceStarted = false;
  final _feed = InsightsFeed();
  void _refresh() {
    if (mounted) setState(() {});
  }

  List<Map<String, dynamic>> get _points => _feed.sleep ?? [];
  int get _count =>
      _points.fold<int>(0, (sum, row) => sum + (row['count'] as num).toInt());
  late Animation<double> _chartAnimation;
  int _days = 30;

  void _setDays(int days) {
    setState(() {
      _days = days;
      _feed.sleep = null;
    });
    _feed.load(sleepMood: true, days: days);
  }

  @override
  void initState() {
    super.initState();
    _feed.addListener(_refresh);
    _feed.load(sleepMood: true, days: _days);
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
    _feed.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InsightsFrame(
      selected: 2,
      days: _days,
      onDays: _setDays,
      children: [
        InsightsStatus(
          onRetry: () => _feed.load(sleepMood: true, days: _days),
          failureCount: _feed.failures,
          loading: _feed.loading && _feed.sleep == null,
          failed: _feed.failed,
          empty: _points.isEmpty,
        ),
        if (_points.isNotEmpty) ...[
          ChartContainer(
            title: 'Sleep & Mood Correlation',
            accessibleLabel:
                'Average mood intensity grouped by sleep quality over $_days days',
            tableColumns: const [
              DataColumn(label: Text('Sleep quality')),
              DataColumn(label: Text('Entries')),
              DataColumn(label: Text('Mood')),
            ],
            tableRows: _points
                .map(
                  (row) => DataRow(
                    cells: [
                      DataCell(Text(row['sleep_quality'].toString())),
                      DataCell(Text(row['count'].toString())),
                      DataCell(
                        Text(
                          moodAverageToDisplay(
                            row['avg_intensity'] as num,
                          ).toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
            legend: const InsightLegend(dashed: 'Sleep quality (1-5)'),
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
              'Each point shows average mood intensity for a sleep quality rating. These are patterns, not causes.',
              '$_count mood entries included a sleep quality rating in the last $_days days.',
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
                moodData: _points
                    .map((row) => (row['avg_intensity'] as num).toDouble())
                    .toList(),
                sleepData: _points
                    .map((row) => (row['sleep_quality'] as num).toDouble())
                    .toList(),
                animationValue: _chartAnimation.value,
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: _points.map((row) => row['sleep_quality'].toString()).map(
              (day) {
                return Text(
                  day,
                  style: AppTextStyles.body2.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textSubtleDark
                        : AppColors.textSubtleLight,
                    fontSize: 12,
                  ),
                );
              },
            ).toList(),
          ),
        ),
      ],
    );
  }
}

class _DualLineChartPainter extends CustomPainter {
  final List<double> moodData;
  final List<double> sleepData;
  final double animationValue;
  final Color surface;

  _DualLineChartPainter({
    required this.surface,
    required this.moodData,
    required this.sleepData,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (moodData.isEmpty || sleepData.isEmpty) return;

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

    if (moodData.length == 1) {
      canvas.drawCircle(
        Offset(0, size.height - moodData[0] / maxData * size.height),
        4,
        Paint()..color = AppColors.primary,
      );
      canvas.drawCircle(
        Offset(0, size.height - sleepData[0] / maxData * size.height),
        4,
        Paint()..color = AppColors.textSubtleLight,
      );
    }
    _drawSleepLine(canvas, size, maxData, pointWidth);
    _drawMoodLine(canvas, size, maxData, pointWidth);
  }

  void _drawSleepLine(
    Canvas canvas,
    Size size,
    double maxData,
    double pointWidth,
  ) {
    final path = Path();
    path.moveTo(0, size.height - (sleepData[0] / maxData) * size.height);

    for (int i = 1; i < sleepData.length; i++) {
      final x = i * pointWidth;
      final y = size.height - (sleepData[i] / maxData) * size.height;

      final currentProgress = (i) / (sleepData.length - 1);
      if (currentProgress <= animationValue) {
        path.lineTo(x, y);
      } else {
        final prevProgress = (i - 1) / (sleepData.length - 1);
        final segmentProgress =
            (animationValue - prevProgress) / (currentProgress - prevProgress);
        final prevX = (i - 1) * pointWidth;
        final prevY = size.height - (sleepData[i - 1] / maxData) * size.height;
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
      distance = 0.0; // Reset for next metric
    }

    final sleepPaint = Paint()
      ..color = AppColors.textSubtleLight
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(dashPath, sleepPaint);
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
        oldDelegate.sleepData != sleepData;
  }
}

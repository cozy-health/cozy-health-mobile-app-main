import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../widgets/insights_frame.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/data/mood_recording_catalog.dart';
import '../widgets/chart_date_axis.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/utils/motion.dart';
import '../widgets/chart_container.dart';
import '../widgets/local_insights.dart';

class MoodTrendScreen extends StatefulWidget {
  const MoodTrendScreen({super.key});

  @override
  State<MoodTrendScreen> createState() => _MoodTrendScreenState();
}

class _MoodTrendScreenState extends State<MoodTrendScreen>
    with SingleTickerProviderStateMixin {
  String _selectedRange = '7 days';
  int get _days => int.parse(_selectedRange.split(' ').first);
  List<Map<String, dynamic>> get _daily => LocalInsights.daily(days: _days);
  String _extreme(bool highest) {
    if (_daily.isEmpty) return '\u2014';
    final rows = [..._daily]
      ..sort(
        (a, b) =>
            (a['avg_intensity'] as num).compareTo(b['avg_intensity'] as num),
      );
    final row = highest ? rows.last : rows.first;
    return "${moodAverageToDisplay(row['avg_intensity'] as num).toStringAsFixed(1)} on ${DateFormat('d MMM').format(DateTime.parse(row['day'] as String))}";
  }

  late AnimationController _controller;
  bool _entranceStarted = false;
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

  void _changeRange(String range) {
    if (_selectedRange == range) return;
    setState(() {
      _selectedRange = range;
    });
    if (shouldReduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = LocalInsights.moods(days: _days);
    final counts = <String, int>{};
    for (final entry in entries) {
      counts[entry.mood] = (counts[entry.mood] ?? 0) + 1;
    }
    final top = counts.isEmpty
        ? null
        : (counts.entries.toList()..sort((a, b) => b.value - a.value))
              .first
              .key;
    final period = switch (_days) {
      7 => 'this week',
      30 => 'in 30 days',
      _ => 'in 90 days',
    };
    return InsightsFrame(
      selected: 0,
      days: _days,
      onDays: (days) => _changeRange('$days days'),
      children: [
        if (top != null) ...[
          WellnessPanel(
            tinted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Most logged mood: ${top[0].toUpperCase()}${top.substring(1)}',
                  style: GoogleFonts.outfit(
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'You logged ${entries.length} entries $period.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (LocalInsights.moods().isEmpty)
          EmptyState(
            title: 'Log a few moods to see patterns.',
            primaryCtaLabel: 'Log a mood',
            onPrimaryCta: () => context.push(AppRouter.moodFeeling),
          )
        else if (entries.length < 3)
          const Text('Log 3 moods to see trends'),
        if (_daily.isNotEmpty) ...[
          ChartContainer(
            title: 'Mood trend ($_selectedRange)',
            accessibleLabel: 'Mood trend chart for $_selectedRange',
            tableColumns: const [
              DataColumn(label: Text('Day')),
              DataColumn(label: Text('Mood')),
            ],
            tableRows: _daily
                .map(
                  (row) => DataRow(
                    cells: [
                      DataCell(Text(row['day'] as String)),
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
            chart: AnimatedBuilder(
              animation: _chartAnimation,
              builder: (context, child) {
                return _buildAreaChart();
              },
            ),
          ),
          const SizedBox(height: 12),
          InsightCardBox(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _buildSummaryRow(
                  'Average',
                  '${LocalInsights.averageText(days: _days)} / 5',
                ),
                const Divider(height: 1),
                _buildSummaryRow('Highest daily avg', _extreme(true)),
                const Divider(height: 1),
                _buildSummaryRow('Lowest daily avg', _extreme(false)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      // The value drops under its label when both cannot share a line.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.labelLarge),
          ],
        ),
      ),
    );
  }

  Widget _buildAreaChart() {
    return Column(
      children: [
        Expanded(
          child: DrawIn(
            child: ChartScale(
              child: CustomPaint(
                size: const Size(double.infinity, double.infinity),
                painter: _MoodAreaChartPainter(
                  data: _daily
                      .map((row) => (row['avg_intensity'] as num).toDouble())
                      .toList(),
                  animationValue: _chartAnimation.value,
                  colors: Theme.of(context).colorScheme,
                  highContrast: MediaQuery.highContrastOf(context),
                ),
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

class _MoodAreaChartPainter extends CustomPainter {
  final List<double> data;
  final double animationValue;
  final ColorScheme colors;
  final bool highContrast;

  _MoodAreaChartPainter({
    required this.data,
    required this.animationValue,
    required this.colors,
    required this.highContrast,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final double maxData = 10;
    final double pointWidth =
        size.width / (data.length > 1 ? data.length - 1 : 1);

    final path = Path();

    path.moveTo(0, size.height - (data[0] / maxData) * size.height);

    for (int i = 1; i < data.length; i++) {
      final x = i * pointWidth;
      final y = size.height - (data[i] / maxData) * size.height;

      // Draw up to animation progress
      final currentProgress = (i) / (data.length - 1);
      if (currentProgress <= animationValue) {
        path.lineTo(x, y);
      } else {
        // Interpolate last point
        final prevProgress = (i - 1) / (data.length - 1);
        final segmentProgress =
            (animationValue - prevProgress) / (currentProgress - prevProgress);

        final prevX = (i - 1) * pointWidth;
        final prevY = size.height - (data[i - 1] / maxData) * size.height;

        final interpX = prevX + (x - prevX) * segmentProgress;
        final interpY = prevY + (y - prevY) * segmentProgress;

        path.lineTo(interpX, interpY);
        break;
      }
    }

    if (animationValue > 0) {
      final gridPaint = Paint()
        ..color = colors.outlineVariant
        ..strokeWidth = highContrast ? 2 : 1
        ..style = PaintingStyle.stroke;
      for (int i = 1; i < 5; i++) {
        final y = size.height * (i / 5);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
      // Intensity is a numeric scale; the table gives the exact values.
      canvas.drawPath(
        path,
        Paint()
          ..color = colors.primary
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      paintChartDots(
        canvas,
        size,
        data,
        maxData,
        line: colors.primary,
        fill: colors.surface,
        progress: animationValue,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MoodAreaChartPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.data != data ||
        oldDelegate.colors != colors ||
        oldDelegate.highContrast != highContrast;
  }
}

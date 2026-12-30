import 'package:google_fonts/google_fonts.dart';
import '../widgets/chart_date_axis.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/theme/app_spacing.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../widgets/local_insights.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';

class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String get _summary =>
      'Cozy Health — ${DateFormat.yMMMM().format(_month)}\n'
      'Based on records saved on this device.\n'
      'Check-ins: ${LocalInsights.moods(month: true, period: _month).length}\n'
      'Average intensity: ${LocalInsights.averageText(month: true, period: _month)} / 5\n'
      'Longest streak: ${LocalInsights.longestStreak(period: _month)} days\n'
      'Common triggers: ${LocalInsights.topTriggers(period: _month)}';
  Future<void> _shareSummary() async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: _summary,
          sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
        ),
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          const SnackBar(
            content: Text('Could not share this summary. Please retry.'),
          ),
        );
      }
    }
  }

  Future<void> _copySummary() async {
    await Clipboard.setData(ClipboardData(text: _summary));
    if (mounted) {
      AppSnackbar.show(
        context,
        const SnackBar(content: Text('Monthly summary copied.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: BackButton(onPressed: () => context.pop()),
        title: Text(
          'Monthly report',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontSize: 26),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: pageGutter,
            vertical: 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Month selector
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.chevron_left,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () => setState(
                      () => _month = DateTime(_month.year, _month.month - 1),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_month),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        textStyle: AppTextStyles.body1.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.chevron_right,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    onPressed:
                        _month.isBefore(
                          DateTime(DateTime.now().year, DateTime.now().month),
                        )
                        ? () => setState(
                            () => _month = DateTime(
                              _month.year,
                              _month.month + 1,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
              SizedBox(height: 12),

              // Stats
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatRow(
                          context,
                          LocalInsights.moods(
                            month: true,
                            period: _month,
                          ).length.toString(),
                          'entries',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatRow(
                          context,
                          LocalInsights.averageText(
                            month: true,
                            period: _month,
                          ),
                          'avg intensity',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatRow(
                          context,
                          LocalInsights.averageSleep(
                                month: true,
                                period: _month,
                              )?.toStringAsFixed(1) ??
                              '\u2014',
                          'avg sleep (1-5)',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatRow(
                          context,
                          '${LocalInsights.longestStreak(period: _month)}-day',
                          'longest streak',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 12),

              // Full width chart
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: AppSurface.border(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mood trend over the month',
                      style: GoogleFonts.outfit(
                        textStyle: AppTextStyles.body1.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 16),
                    if (LocalInsights.moods(
                          month: true,
                          period: _month,
                        ).length <
                        3)
                      const Text('Log 3 moods to see trends'),
                    SizedBox(
                      height: 120,
                      child: DrawIn(
                        child: ChartScale(
                          child: CustomPaint(
                            size: const Size(double.infinity, double.infinity),
                            painter: _MonthlyAreaChartPainter(
                              _month,
                              Theme.of(context).colorScheme.surface,
                              Theme.of(context).colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ChartDateAxis(days: _axis()),
                  ],
                ),
              ),
              SizedBox(height: 12),

              // Top Triggers
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: AppSurface.border(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Top triggers',
                      style: GoogleFonts.outfit(
                        textStyle: AppTextStyles.body1.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      LocalInsights.topTriggers(period: _month),
                      style: AppTextStyles.body1.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),

              // What helped
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: AppSurface.border(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What helped',
                      style: GoogleFonts.outfit(
                        textStyle: AppTextStyles.body1.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      LocalInsights.moods(month: true, period: _month)
                              .expand(
                                (entry) => entry.copingStrategies ?? <String>[],
                              )
                              .toSet()
                              .join(', ')
                              .isEmpty
                          ? 'No coping strategies logged yet.'
                          : LocalInsights.moods(month: true, period: _month)
                                .expand(
                                  (entry) =>
                                      entry.copingStrategies ?? <String>[],
                                )
                                .toSet()
                                .join(', '),
                      style: AppTextStyles.body1.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              AppButton(
                text: 'Share monthly summary',
                onPressed: _shareSummary,
              ),
              SizedBox(height: 16),
              AppButton(
                text: 'Copy monthly summary',
                isOutlined: true,
                onPressed: _copySummary,
              ),
              SizedBox(height: 64),
            ],
          ),
        ),
      ),
    );
  }

  /// First, middle and last logged days, so long month names never wrap.
  List<String> _axis() {
    final days = LocalInsights.daily(month: true, period: _month);
    if (days.isEmpty) return const [];
    return [
      for (final index in {0, days.length ~/ 2, days.length - 1})
        DateFormat(
          'd MMM',
        ).format(DateTime.parse(days[index]['day'] as String)),
    ];
  }

  Widget _buildStatRow(BuildContext context, String value, String label) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.outfit(
              textStyle: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyAreaChartPainter extends CustomPainter {
  _MonthlyAreaChartPainter(this._month, this._surface, this._grid);
  final DateTime _month;
  final Color _surface, _grid;
  @override
  void paint(Canvas canvas, Size size) {
    final data = LocalInsights.daily(
      month: true,
      period: _month,
    ).map((row) => (row['avg_intensity'] as num).toDouble()).toList();
    if (data.isEmpty) return;

    final double maxData = 10;
    final double pointWidth =
        size.width / (data.length > 1 ? data.length - 1 : 1);

    final grid = Paint()
      ..color = _grid
      ..strokeWidth = 1;
    for (var i = 1; i < 5; i++) {
      final y = size.height * (i / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final path = Path()
      ..moveTo(0, size.height - (data[0] / maxData) * size.height);
    for (int i = 1; i < data.length; i++) {
      path.lineTo(
        i * pointWidth,
        size.height - (data[i] / maxData) * size.height,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    paintChartDots(
      canvas,
      size,
      data,
      maxData,
      line: AppColors.primary,
      fill: _surface,
    );
  }

  @override
  bool shouldRepaint(covariant _MonthlyAreaChartPainter oldDelegate) => true;
}

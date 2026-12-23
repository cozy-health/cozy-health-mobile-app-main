import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'insights_tabs.dart';

/// The shared shape of the four insight views.
class InsightsFrame extends StatelessWidget {
  const InsightsFrame({
    super.key,
    required this.selected,
    required this.days,
    required this.onDays,
    required this.children,
  });

  final int selected;
  final int days;
  final ValueChanged<int> onDays;
  final List<Widget> children;

  static const _ranges = [7, 30, 90];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: BackButton(onPressed: () => context.pop()),
      title: Text(
        'Insights',
        style: Theme.of(
          context,
        ).textTheme.headlineMedium?.copyWith(fontSize: 26),
      ),
      centerTitle: false,
      bottom: InsightsTabs(selected: selected),
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(pageGutter, 4, pageGutter, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WellnessSegments(
                      labels: const ['7 days', '30 days', '90 days'],
                      selected: _ranges.indexOf(days),
                      keyPrefix: 'insights-range',
                      onSelected: (index) => onDays(_ranges[index]),
                    ),
                    const SizedBox(height: 12),
                    ...children,
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: InsightCardBox(
                    child: ListTile(
                      title: Text(
                        'Monthly report',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        DateFormat('MMMM yyyy').format(DateTime.now()),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push(AppRouter.insightsMonthlyReport),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// White rounded card used across the insight views.
class InsightCardBox extends StatelessWidget {
  const InsightCardBox({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
  }
}

/// "What we noticed" and similar text cards.
class InsightNote extends StatelessWidget {
  const InsightNote({super.key, required this.lines});
  final List<String> lines;

  @override
  Widget build(BuildContext context) => InsightCardBox(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What we noticed',
          style: GoogleFonts.outfit(
            textStyle: Theme.of(context).textTheme.titleMedium,
            fontWeight: FontWeight.w600,
          ),
        ),
        for (final line in lines) ...[
          const SizedBox(height: 8),
          Text(line, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    ),
  );
}

/// Key for a solid or dashed chart line.
class InsightLegend extends StatelessWidget {
  const InsightLegend({super.key, required this.dashed});
  final String dashed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    return Wrap(
      spacing: 16,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '\u2014 ',
                style: TextStyle(color: wellnessAccentInk(context)),
              ),
              const TextSpan(text: 'Mood'),
            ],
          ),
          style: style,
        ),
        Text('- - $dashed', style: style),
      ],
    );
  }
}

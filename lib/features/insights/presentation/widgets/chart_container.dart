import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:flutter/material.dart';
import 'data_table_view.dart';

class ChartContainer extends StatelessWidget {
  final Widget chart;
  final double height;
  final String? title;
  final Widget? legend;
  final String accessibleLabel;
  final List<DataRow> tableRows;
  final List<DataColumn> tableColumns;

  const ChartContainer({
    super.key,
    required this.chart,
    this.height = 190,
    this.title,
    this.legend,
    required this.accessibleLabel,
    required this.tableRows,
    required this.tableColumns,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: AppSurface.border(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: accessibleLabel,
            child: Container(
              padding: const EdgeInsets.all(16),
              height: height,
              child: chart,
            ),
          ),
          if (legend != null)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: legend!,
            ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DataTableView(
                    title: title ?? 'Data table',
                    columns: tableColumns,
                    rows: tableRows,
                  ),
                ),
              ),
              child: const Text('Read as table'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

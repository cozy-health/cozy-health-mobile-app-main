import 'package:flutter/material.dart';

/// A bounded set of evenly spaced ticks; the data table retains every date.
class ChartDateAxis extends StatelessWidget {
  const ChartDateAxis({super.key, required this.days});

  final List<String> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: ChartScale.width),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth = MediaQuery.textScalerOf(context).scale(48);
          final count = (constraints.maxWidth / labelWidth).floor().clamp(
            1,
            days.length < 3 ? days.length : 3,
          );
          return Row(
            children: [
              for (var tick = 0; tick < count; tick++)
                Expanded(
                  child: Text(
                    days[count == 1
                        ? 0
                        : (tick * (days.length - 1) / (count - 1)).round()],
                    textAlign: count == 1 || tick == 0
                        ? TextAlign.left
                        : tick == count - 1
                        ? TextAlign.right
                        : TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Mood strength, 1 to 5, up the side of a chart whose top edge is 5.
class ChartScale extends StatelessWidget {
  const ChartScale({super.key, required this.child});

  static const width = 20.0;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: width),
          child: child,
        ),
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: width,
          child: ExcludeSemantics(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var value = 1; value <= 5; value++)
                  Align(
                    alignment: Alignment(-1, 1 - value * 2 / 5),
                    child: Text('$value', style: style),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A dot on each logged value, on the same scale as the line. Long ranges skip
/// them, where they would run together.
void paintChartDots(
  Canvas canvas,
  Size size,
  List<double> data,
  double maxData, {
  required Color line,
  required Color fill,
  double progress = 1,
}) {
  if (data.length > 31) return;
  final step = size.width / (data.length > 1 ? data.length - 1 : 1);
  for (var i = 0; i < data.length; i++) {
    if (data.length > 1 && i / (data.length - 1) > progress) break;
    final point = Offset(i * step, size.height * (1 - data[i] / maxData));
    canvas.drawCircle(point, 3.5, Paint()..color = fill);
    canvas.drawCircle(
      point,
      3.5,
      Paint()
        ..color = line
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }
}

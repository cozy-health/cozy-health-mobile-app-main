import '../../../../../core/utils/motion.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/cozy_colors.dart';
import '../../../../../core/widgets/app_pressable.dart';
import '../../../../../core/widgets/wellness_panel.dart';

class StepHeading extends StatelessWidget {
  const StepHeading({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 16),
        Text(
          subtitle!,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
      const SizedBox(height: 24),
    ],
  );
}

class MultiSelectCards extends StatelessWidget {
  const MultiSelectCards({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onToggle,
  });
  final String title;
  final Map<String, IconData> options;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), w = context.cozyColors.wellness;
    final ink = wellnessAccentInk(context);
    final labelStyle = t.textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: w.primaryText(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: t.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
        SizedBox(height: w.contentGap),
        LayoutBuilder(
          builder: (context, box) {
            final widest = options.keys
                .map((label) {
                  final painter = TextPainter(
                    text: TextSpan(text: label, style: labelStyle),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout();
                  final width = painter.width;
                  painter.dispose();
                  return width;
                })
                .reduce((a, b) => a > b ? a : b);
            final required =
                widest + w.preferenceIcon + w.contentGap * 2 + w.small + 4;
            final columnWidth = (box.maxWidth - w.small) / 2;
            final width = columnWidth >= required ? columnWidth : box.maxWidth;
            return Wrap(
              spacing: w.small,
              runSpacing: w.small,
              children: [
                for (final option in options.entries)
                  SizedBox(
                    width: width,
                    child: AppPressable(
                      key: ValueKey('preference-${option.key}'),
                      label: option.key,
                      selected: selected.contains(option.key),
                      onPressed: () => onToggle(option.key),
                      child: AnimatedContainer(
                        duration: motionDuration(
                          context,
                          const Duration(milliseconds: 200),
                        ),
                        constraints: const BoxConstraints(minHeight: 60),
                        padding: EdgeInsets.symmetric(
                          horizontal: w.contentGap,
                          vertical: w.small,
                        ),
                        decoration: BoxDecoration(
                          color: selected.contains(option.key)
                              ? w.accentPanel(t.colorScheme)
                              : t.colorScheme.surface,
                          border: Border.all(
                            width: selected.contains(option.key) ? 2 : 1,
                            color: selected.contains(option.key)
                                ? ink
                                : t.colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(w.tileRadius),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(option.key, style: labelStyle),
                            ),
                            SizedBox(width: w.tight),
                            _PreferenceCheck(
                              selected: selected.contains(option.key),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class SingleSelectCards extends StatelessWidget {
  const SingleSelectCards({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
  });
  final String title;
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StepHeading(title: title),
      RadioGroup<String>(
        groupValue: selected,
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
        child: Column(
          children: [
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: selected == option
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: RadioListTile<String>(
                    title: Text(option),
                    value: option,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _PreferenceCheck extends StatelessWidget {
  const _PreferenceCheck({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final size = context.cozyColors.wellness.preferenceIcon;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected ? colors.primary : null,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: selected ? colors.primary : colors.outline,
          width: 1.5,
        ),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 14, color: colors.onPrimary)
          : null,
    );
  }
}

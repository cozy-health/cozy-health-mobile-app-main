import 'package:flutter/material.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// "1 of 2" bar shared by the two short setup steps after sign-up.
class SetupProgress extends StatelessWidget {
  const SetupProgress({super.key, required this.step, this.total = 2});
  final int step, total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Step $step of $total',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: i < step
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          const SizedBox(width: 6),
          Text(
            '$step of $total',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class SetupSkipButton extends StatelessWidget {
  const SetupSkipButton({
    super.key,
    required this.text,
    required this.onPressed,
  });
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: wellnessAccentInk(context),
        ),
      ),
      child: AppButton(
        text: text,
        role: AppButtonRole.tertiary,
        onPressed: onPressed,
      ),
    );
  }
}

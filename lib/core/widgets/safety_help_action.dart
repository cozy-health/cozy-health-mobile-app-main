import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_router.dart';
import '../theme/cozy_colors.dart';
import 'app_pressable.dart';

class SafetyHelpAction extends StatelessWidget {
  const SafetyHelpAction({super.key, this.providerNote = false});

  final bool providerNote;

  @override
  Widget build(BuildContext context) {
    final label = providerNote
        ? 'Messages here are not read in real time. If you feel unsafe, reach someone you trust.'
        : 'Help';
    final text = Text(
      label,
      style: providerNote
          ? Theme.of(context).textTheme.bodyMedium
          : Theme.of(context).textTheme.labelLarge,
    );
    return AppPressable(
      label: label,
      onPressed: () => context.push(AppRouter.crisisHub),
      child: providerNote
          ? _note(context, text)
          : SizedBox(
              width: context.cozyColors.recording.touch,
              height: context.cozyColors.recording.touch,
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: text),
              ),
            ),
    );
  }

  /// The warning and the way to help, in one box.
  Widget _note(BuildContext context, Widget text) {
    final theme = Theme.of(context), c = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.primary.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 18, color: c.primary),
          const SizedBox(width: 10),
          Expanded(child: text),
          const SizedBox(width: 10),
          Text('Help', style: theme.textTheme.labelLarge),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    );
  }
}

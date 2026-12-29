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
    final w = context.cozyColors.wellness;
    final text = Text(
      label,
      style: providerNote
          ? w.bodyStyle.copyWith(
              fontSize: w.tabCaption,
              height: 1.35,
              color: w.tabText(Theme.of(context).brightness == Brightness.dark),
            )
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: context.cozyColors.wellness.tabFill(
          theme.brightness == Brightness.dark,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 12, color: c.primary),
          const SizedBox(width: 6),
          Expanded(child: text),
          const SizedBox(width: 6),
          Text(
            'Help',
            style: TextStyle(
              fontSize: context.cozyColors.wellness.tabCaption,
              fontWeight: FontWeight.w600,
              color: c.primary,
            ),
          ),
          Icon(Icons.chevron_right, size: 12, color: c.primary),
        ],
      ),
    );
  }
}

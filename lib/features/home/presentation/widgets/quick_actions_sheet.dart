import 'package:flutter/material.dart';
import '../../../../core/widgets/wellness_sheet.dart';

Future<void> showQuickActionsSheet(
  BuildContext context, {
  required VoidCallback onMood,
  required VoidCallback onJournal,
  required VoidCallback onProvider,
  required VoidCallback onBreathe,
  VoidCallback? onGround,
  VoidCallback? onContact,
}) async {
  final action = await showWellnessSheet<int>(
    context: context,
    builder: (context) => QuickActionsSheet(
      onSelected: (i) => Navigator.pop(context, i),
      showGrounding: onGround != null,
      showContact: onContact != null,
    ),
  );
  if (!context.mounted || action == null) return;
  [
    onMood,
    onJournal,
    onProvider,
    onBreathe,
    onGround,
    onContact,
  ][action]?.call();
}

class QuickActionsSheet extends StatelessWidget {
  const QuickActionsSheet({
    super.key,
    required this.onSelected,
    this.showGrounding = false,
    this.showContact = false,
  });
  final ValueChanged<int> onSelected;
  final bool showGrounding;
  final bool showContact;
  @override
  Widget build(BuildContext context) => WellnessSheet(
    title: 'What would you like to do?',
    children: [
      WellnessSheetOption(
        outlined: false,
        key: const ValueKey('quick-mood'),
        label: 'Check in with your mood',
        subtitle: 'Record how you feel right now.',
        onPressed: () => onSelected(0),
      ),
      WellnessSheetOption(
        outlined: false,
        key: const ValueKey('quick-journal'),
        label: 'Open your journal',
        subtitle: 'Read saved entries or start a new one.',
        onPressed: () => onSelected(1),
      ),
      WellnessSheetOption(
        outlined: false,
        key: const ValueKey('quick-provider'),
        label: 'Your provider',
        subtitle: 'Open your provider area.',
        onPressed: () => onSelected(2),
      ),
      WellnessSheetOption(
        outlined: false,
        key: const ValueKey('quick-breathing'),
        label: 'Start breathing',
        subtitle: 'Follow a timed breathing exercise.',
        onPressed: () => onSelected(3),
      ),
      if (showGrounding)
        WellnessSheetOption(
          outlined: false,
          label: 'Try grounding',
          subtitle: 'Work through a guided grounding exercise.',
          onPressed: () => onSelected(4),
        ),
      if (showContact)
        WellnessSheetOption(
          outlined: false,
          label: 'Contact next of kin',
          subtitle: 'Open your saved support contact.',
          onPressed: () => onSelected(5),
        ),
    ],
  );
}

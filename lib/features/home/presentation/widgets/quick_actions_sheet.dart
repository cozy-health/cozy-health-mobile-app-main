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
    showClose: false,
    footer: TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: const Text('Cancel'),
    ),
    children: [
      WellnessSheetOption(
        key: const ValueKey('quick-mood'),
        label: 'Check in with your mood',
        subtitle: 'Record how you feel right now',
        onPressed: () => onSelected(0),
      ),
      WellnessSheetOption(
        key: const ValueKey('quick-journal'),
        label: 'Open your journal',
        subtitle: 'Read or write',
        onPressed: () => onSelected(1),
      ),
      WellnessSheetOption(
        key: const ValueKey('quick-provider'),
        label: 'Your provider',
        subtitle: 'Messages and sharing',
        onPressed: () => onSelected(2),
      ),
      WellnessSheetOption(
        key: const ValueKey('quick-breathing'),
        label: 'Start breathing',
        subtitle: 'A timed exercise',
        onPressed: () => onSelected(3),
      ),
      if (showGrounding)
        WellnessSheetOption(
          label: 'Try grounding',
          subtitle: 'A guided exercise',
          onPressed: () => onSelected(4),
        ),
      if (showContact)
        WellnessSheetOption(
          label: 'Contact next of kin',
          subtitle: 'Your saved contact',
          onPressed: () => onSelected(5),
        ),
    ],
  );
}

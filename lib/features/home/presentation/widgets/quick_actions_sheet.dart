import 'package:flutter/material.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/app_pressable.dart';

/// Shortcuts for things that have no button of their own on the screen. The
/// tabs and the heart already cover Journal, Provider and next of kin.
Future<void> showQuickActionsSheet(
  BuildContext context, {
  required VoidCallback onMood,
  required VoidCallback onWrite,
  required VoidCallback onBreathe,
  required VoidCallback onGround,
}) async {
  final action = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(),
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: .6),
    sheetAnimationStyle: shouldReduceMotion(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) =>
        QuickActionsSheet(onSelected: (i) => Navigator.pop(context, i)),
  );
  if (!context.mounted || action == null) return;
  [onMood, onWrite, onBreathe, onGround][action]();
}

class QuickActionsSheet extends StatelessWidget {
  const QuickActionsSheet({super.key, required this.onSelected});
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget tile(
      int index,
      String key,
      IconData icon,
      String label,
      String hint,
      Color accent,
    ) => AppPressable(
      key: ValueKey(key),
      label: '$label. $hint',
      onPressed: () {
        AppHaptics.medium();
        onSelected(index);
      },
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 118),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              accent.withValues(alpha: dark ? .2 : .14),
              Theme.of(context).colorScheme.surface,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: accent),
              const SizedBox(height: 34),
              Text(label, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ),
    );
    final tiles = [
      tile(
        0,
        'quick-mood',
        Icons.mood_rounded,
        'Check in',
        'Record how you feel right now',
        dark ? const Color(0xFFF5B82E) : const Color(0xFF9A6A00),
      ),
      tile(
        1,
        'quick-write',
        Icons.edit_note_rounded,
        'Write an entry',
        'Open a blank journal entry',
        dark ? const Color(0xFF6FA8FF) : const Color(0xFF005FD6),
      ),
      tile(
        2,
        'quick-breathing',
        Icons.air_rounded,
        'Breathe',
        'A timed exercise',
        dark ? const Color(0xFF8FD3FF) : const Color(0xFF00708F),
      ),
      tile(
        3,
        'quick-ground',
        Icons.spa_outlined,
        'Ground yourself',
        'A guided exercise',
        dark ? const Color(0xFF5FD39A) : const Color(0xFF14764A),
      ),
    ];
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (large)
            for (final item in tiles)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: item)
          else
            for (var row = 0; row < 2; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  spacing: 10,
                  children: [
                    Expanded(child: tiles[row * 2]),
                    Expanded(child: tiles[row * 2 + 1]),
                  ],
                ),
              ),
          Center(
            child: IconButton.filledTonal(
              tooltip: 'Close',
              iconSize: 24,
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

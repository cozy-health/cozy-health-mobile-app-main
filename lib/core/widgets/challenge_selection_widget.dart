import 'package:flutter/material.dart';
import 'app_pressable.dart';

class ChallengeSelectionWidget extends StatelessWidget {
  const ChallengeSelectionWidget({
    super.key,
    required this.challenges,
    required this.selectedChallenges,
    required this.onChallengeToggle,
  });

  final List<String> challenges;
  final List<String> selectedChallenges;
  final ValueChanged<String> onChallengeToggle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const gap = 8.0;
    return LayoutBuilder(
      builder: (context, box) {
        final stacked =
            box.maxWidth < 270 ||
            MediaQuery.textScalerOf(context).scale(14) > 21;
        final width = stacked ? box.maxWidth : (box.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final challenge in challenges)
              AppPressable(
                label: challenge,
                selected: selectedChallenges.contains(challenge),
                onPressed: () => onChallengeToggle(challenge),
                child: Container(
                  width: width,
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      colors.primary.withValues(
                        alpha: selectedChallenges.contains(challenge)
                            ? .13
                            : .045,
                      ),
                      colors.surface,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selectedChallenges.contains(challenge)
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                  ),
                  child: Text(challenge),
                ),
              ),
          ],
        );
      },
    );
  }
}

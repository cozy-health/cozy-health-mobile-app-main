import 'package:flutter/material.dart';
import '../../../../core/widgets/app_pressable.dart';

/// A short list of ways in, shown where Community would otherwise be blank.
class CommunityPrompts extends StatelessWidget {
  const CommunityPrompts({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
  });
  final String title, subtitle;
  final List<(String, String, VoidCallback?)> items;

  static const _marks = [
    Color(0xFF6FA8FF),
    Color(0xFF5FD39A),
    Color(0xFFF5B82E),
    Color(0xFFFF7A45),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        for (final (index, (label, hint, onTap)) in items.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppPressable(
              label: '$label. $hint',
              onPressed: onTap,
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _marks[index % _marks.length],
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label, style: theme.textTheme.titleSmall),
                            Text(hint, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

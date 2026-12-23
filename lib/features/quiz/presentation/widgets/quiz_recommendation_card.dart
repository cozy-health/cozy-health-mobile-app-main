import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/wellness_panel.dart';

class QuizRecommendationCard extends StatelessWidget {
  final VoidCallback onTap;

  const QuizRecommendationCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppSurface.tint(
            context,
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          ),
          borderRadius: BorderRadius.circular(16),
          border: AppSurface.border(context),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                shape: BoxShape.circle,
              ),
              child: const Text('🧠', style: TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recommended for you',
                    style: AppTextStyles.body2.copyWith(
                      color: wellnessAccentInk(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stress & Anxiety Assessment',
                    style: AppTextStyles.body1.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Based on your recent moods, this might be helpful.',
                    style: AppTextStyles.body2.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: wellnessAccentInk(context),
            ),
          ],
        ),
      ),
    );
  }
}

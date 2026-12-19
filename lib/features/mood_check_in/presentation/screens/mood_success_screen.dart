import '../../../../core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/app_scroll_body.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../gen/assets.gen.dart';
import '../../../../utils/responsive_extensions.dart';
import '../../../../core/widgets/app_button.dart';

class MoodSuccessScreen extends StatelessWidget {
  final String userName;
  final String selectedFeeling;
  final List<String> selectedReasons;
  final List<String> selectedCoping;
  final String journalText;

  const MoodSuccessScreen({
    super.key,
    this.userName = 'Cordelia',
    required this.selectedFeeling,
    required this.selectedReasons,
    required this.selectedCoping,
    required this.journalText,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w),
          child: AppScrollBody(
            child: Column(
              children: [
                const Spacer(flex: 2),

                // Confetti + Great Job illustration
                PopIn(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Assets.png.confetti.image(
                        height: 220,
                        width: 220,
                        fit: BoxFit.contain,
                      ),

                      Positioned(
                        top: 45,
                        child: Text(
                          'Great Job!',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                            height: 1.0,
                            shadows: [
                              Shadow(
                                color: Theme.of(
                                  context,
                                ).colorScheme.shadow.withValues(alpha: 0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                8.sh,

                // Personalized message
                Text(
                  'Well done, $userName',
                  style: AppTextStyles.heading1.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),

                2.sh,

                Text(
                  'You have completed the mood check in for today',
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),

                3.sh,

                // Optional summary
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    border: AppSurface.border(context),
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mood Summary',
                        style: AppTextStyles.heading2.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      2.sh,

                      Text(
                        'Feeling: $selectedFeeling',
                        style: AppTextStyles.body1.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),

                      1.sh,

                      Text(
                        'Reasons: ${selectedReasons.join(', ')}',
                        style: AppTextStyles.body1.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),

                      1.sh,

                      Text(
                        'Coping: ${selectedCoping.join(', ')}',
                        style: AppTextStyles.body1.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),

                      if (journalText.isNotEmpty) ...[
                        2.sh,

                        Text(
                          'Journal:',
                          style: AppTextStyles.body1.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        1.sh,

                        Text(
                          journalText,
                          style: AppTextStyles.body1.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const Spacer(flex: 3),

                Padding(
                  padding: EdgeInsets.only(bottom: 4.h),
                  child: Column(
                    children: [
                      AppButton(
                        text: 'Back to Home',
                        onPressed: () => context.go(AppRouter.home),
                      ),
                      1.5.sh,
                      const SizedBox(height: 12),
                      AppButton(
                        text: 'Log another',
                        onPressed: () => context.go(AppRouter.moodFeeling),
                        isOutlined: true,
                      ),
                      1.5.sh,
                      TextButton(
                        onPressed: () => context.push(AppRouter.moodHistory),
                        child: const Text('See past entries'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

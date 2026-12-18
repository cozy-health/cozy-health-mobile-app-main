import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/wellness_panel.dart';

class CongratulationsScreen extends StatelessWidget {
  const CongratulationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = context.cozyColors.wellness;
    return Scaffold(
      backgroundColor: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w.onboardingContentWidth),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.all(w.section),
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: w.face,
                  color: wellnessAccentInk(context),
                ),
                SizedBox(height: w.section),
                Text(
                  'Your account is ready',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                SizedBox(height: w.contentGap),
                const Text(
                  'Choose what you want support with. You can start at your own pace.',
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: w.section),
                AppButton(
                  text: 'Continue',
                  key: const ValueKey('account-ready-continue'),
                  onPressed: () => context.go(AppRouter.home),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/onboarding_service.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../data/onboarding_data.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _saving = false;
  bool _showedDetails = false;

  Future<void> _continue() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await OnboardingService().markOnboardingComplete();
      if (mounted) context.go(AppRouter.welcome);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackbar.show(
        context,
        AppSnackbar.error('Could not continue. Please try again.'),
      );
    }
  }

  Widget _logo(BuildContext context) => Center(
    child: SvgPicture.asset(
      'assets/svg/logo.svg',
      width: context.cozyColors.wellness.launchIcon,
      height: context.cozyColors.wellness.launchIcon,
      excludeFromSemantics: true,
    ),
  );

  void _learnMore() {
    setState(() => _showedDetails = true);
    showWellnessSheet<void>(
      context: context,
      builder: (context) {
        final w = context.cozyColors.wellness;
        final theme = Theme.of(context);
        return WellnessSheet(
          title: 'Get to know Cozy',
          children: [
            for (final page in OnboardingData.pages.skip(1)) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(w.tileRadius),
                child: ColoredBox(
                  color: w.artworkSurface,
                  child: SizedBox(
                    height: w.onboardingArtworkHeight,
                    child: Image.asset(
                      page.asset,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              SizedBox(height: w.contentGap),
              Text(page.title, style: theme.textTheme.titleLarge),
              SizedBox(height: w.small),
              Text(page.description, style: theme.textTheme.bodyMedium),
              SizedBox(height: w.section),
            ],
            AppButton(
              text: 'Close',
              role: AppButtonRole.secondary,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    final page = OnboardingData.pages.first;
    return Scaffold(
      backgroundColor: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w.onboardingContentWidth),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(w.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: w.onboardingArtworkHeight,
                    child:
                        _showedDetails ||
                            MediaQuery.disableAnimationsOf(context)
                        ? _logo(context)
                        : Image.asset(
                            'assets/png/cozy-onboarding-v2.webp',
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => _logo(context),
                          ),
                  ),
                  SizedBox(height: w.section),
                  Text(
                    page.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  SizedBox(height: w.contentGap),
                  Text(
                    page.description,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  SizedBox(height: w.section),
                  AppButton(
                    key: const ValueKey('onboarding-start'),
                    text: 'Get started',
                    isLoading: _saving,
                    onPressed: _saving ? null : _continue,
                  ),
                  SizedBox(height: w.small),
                  AppButton(
                    key: const ValueKey('onboarding-learn-more'),
                    text: 'Learn more',
                    role: AppButtonRole.tertiary,
                    onPressed: _saving ? null : _learnMore,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

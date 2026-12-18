import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../gen/assets.gen.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/guest_session_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../widgets/auth_ui.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _enteringGuest = false;

  Future<void> _enterGuest() async {
    if (_enteringGuest) return;
    setState(() => _enteringGuest = true);
    try {
      await TokenStorage().clearToken();
      await GuestSessionService().enterGuestSession();
      if (mounted) context.go(AppRouter.home);
    } catch (_) {
      if (!mounted) return;
      setState(() => _enteringGuest = false);
      AppSnackbar.show(
        context,
        AppSnackbar.error('Could not start guest mode. Please try again.'),
      );
    }
  }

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
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w.onboardingContentWidth),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(w.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SvgPicture.asset(
                        Assets.svg.logo,
                        width: w.streakIcon,
                        height: w.streakIcon,
                        excludeFromSemantics: true,
                      ),
                      SizedBox(width: w.small),
                      Flexible(
                        child: Text(
                          'Cozy Health',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: w.contentGap),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(w.radius),
                    child: SizedBox(
                      height: w.onboardingArtworkHeight,
                      child: ColoredBox(
                        color: w.artworkSurface,
                        child: Image.asset(
                          'assets/png/auth_welcome_artwork.png',
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: w.section),
                  Text(
                    'A quiet space to be yourself.',
                    style: theme.textTheme.headlineMedium,
                  ),
                  SizedBox(height: w.contentGap),
                  Text(
                    'Check in with your feelings, reflect with guided journaling, and find people who understand.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  SizedBox(height: w.section),
                  AppButton(
                    key: const ValueKey('welcome-create-account'),
                    text: 'Create an account',
                    onPressed: _enteringGuest
                        ? null
                        : () => context.push(AppRouter.createAccount),
                  ),
                  SizedBox(height: w.small),
                  AppButton(
                    key: const ValueKey('welcome-login'),
                    text: 'Log In',
                    role: AppButtonRole.secondary,
                    onPressed: _enteringGuest
                        ? null
                        : () => context.push(AppRouter.login),
                  ),
                  SizedBox(height: w.small),
                  AppButton(
                    key: const ValueKey('welcome-guest'),
                    text: 'Continue as Guest',
                    role: AppButtonRole.tertiary,
                    isLoading: _enteringGuest,
                    onPressed: _enteringGuest ? null : _enterGuest,
                  ),
                  Text(
                    'Try mood check-ins without an account. Your guest check-ins stay on this device.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: w.section),
                  const LegalFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

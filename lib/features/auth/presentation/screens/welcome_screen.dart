import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../gen/assets.gen.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/guest_session_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../widgets/auth_ui.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _enteringGuest = false;
  bool _guestEntryFailed = false;

  Future<void> _enterGuest() async {
    if (_enteringGuest) return;
    setState(() {
      _enteringGuest = true;
      _guestEntryFailed = false;
    });
    try {
      await TokenStorage().clearToken();
      await GuestSessionService().enterGuestSession();
      if (mounted) context.go(AppRouter.home);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enteringGuest = false;
        _guestEntryFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = context.cozyColors.wellness;
    final compact =
        MediaQuery.sizeOf(context).height <= w.onboardingCompactHeight ||
        MediaQuery.textScalerOf(context).scale(w.label) > w.label + w.tight;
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
                  if (!compact)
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
                  if (!compact) ...[
                    SizedBox(height: w.contentGap),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(w.radius),
                      child: SizedBox(
                        height: w.onboardingArtworkHeight,
                        child: ColorFiltered(
                          colorFilter: w.artworkDim(
                            Theme.of(context).brightness,
                          ),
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
                    ),
                  ],
                  SizedBox(height: compact ? w.contentGap : w.section),
                  Text(
                    'A quiet space to be yourself.',
                    style: theme.textTheme.headlineMedium,
                  ),
                  SizedBox(height: w.contentGap),
                  Text(
                    compact
                        ? 'Check in, journal, or find support.'
                        : 'Check in with your feelings, reflect with guided journaling, and find people who understand.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  SizedBox(height: compact ? w.contentGap : w.section),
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
                  if (_guestEntryFailed)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        "Couldn't start guest mode. Try again.",
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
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

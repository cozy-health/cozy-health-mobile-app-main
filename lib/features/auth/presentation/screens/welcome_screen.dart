import '../../../../core/widgets/wellness_panel.dart';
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
    final muted = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget tall(Widget button) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: button,
    );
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
            child: LayoutBuilder(
              builder: (context, space) {
                // The art takes whatever the words and buttons leave free.
                final artHeight = (space.maxHeight - 454).clamp(0.0, 348.0);
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: w.introInset,
                    vertical: w.tight,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SvgPicture.asset(
                            Assets.svg.logo,
                            width: 30,
                            height: 28,
                            excludeFromSemantics: true,
                          ),
                          SizedBox(width: w.small),
                          Flexible(
                            child: Text(
                              'Cozy Health',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 17,
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!compact && artHeight > 80)
                        SizedBox(
                          height: artHeight,
                          child: OverflowBox(
                            alignment: Alignment.bottomCenter,
                            minWidth: 0,
                            maxWidth: (space.maxWidth - 20).clamp(
                              0.0,
                              w.welcomeArt(theme.brightness == Brightness.dark),
                            ),
                            child: Image.asset(
                              'assets/png/intro_emotions_clear.png',
                              width: double.infinity,
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomCenter,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      const SizedBox(height: 22),
                      Text(
                        'A quiet space\nto be yourself',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: w.small),
                      Text(
                        compact
                            ? 'Check in, journal, or find support.'
                            : 'Check in with your feelings, reflect with guided journaling, and find people who understand.',
                        textAlign: TextAlign.center,
                        style: w.entryBody(context).copyWith(height: 1.45),
                      ),
                      SizedBox(height: w.section),
                      tall(
                        AppButton(
                          key: const ValueKey('welcome-create-account'),
                          text: 'Create an account',
                          onPressed: _enteringGuest
                              ? null
                              : () => context.push(AppRouter.createAccount),
                        ),
                      ),
                      SizedBox(height: w.small),
                      tall(
                        OutlinedButton(
                          key: const ValueKey('welcome-login'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: wellnessAccentInk(context),
                            side: BorderSide(
                              color: theme.colorScheme.primary,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: _enteringGuest
                              ? null
                              : () => context.push(AppRouter.login),
                          child: const Text('Log in'),
                        ),
                      ),
                      SizedBox(height: w.small),
                      TextButton(
                        key: const ValueKey('welcome-guest'),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurface,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _enteringGuest ? null : _enterGuest,
                        child: _enteringGuest
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Continue as guest'),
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
                        'Guest check-ins stay on this device.',
                        textAlign: TextAlign.center,
                        style: muted,
                      ),
                      SizedBox(height: w.small),
                      const LegalFooter(),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

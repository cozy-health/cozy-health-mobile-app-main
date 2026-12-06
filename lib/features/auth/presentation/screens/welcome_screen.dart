import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../gen/assets.gen.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/services/guest_session_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../widgets/auth_ui.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SvgPicture.asset(Assets.svg.logo, width: 34, height: 34),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Cozy Health',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      height: 214,
                      child: ColoredBox(
                        color: theme.brightness == Brightness.dark
                            ? const Color(0xFF513A2B)
                            : const Color(0xFFFFDDC2),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Image.asset(
                            'assets/png/auth_welcome_artwork.png',
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'A quiet space to be yourself.',
                    style: AppTextStyles.heading1.copyWith(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      height: 1.13,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Check in with your feelings, reflect with guided journaling, and find people who understand.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your journey is personal. Your space is private.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 28),
                  AuthPrimaryButton(
                    text: 'Create an account',
                    onPressed: () => context.push(AppRouter.createAccount),
                  ),
                  const SizedBox(height: 9),
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: Color.alphaBlend(
                        colors.primary.withValues(alpha: .14),
                        colors.surface,
                      ),
                      foregroundColor: colors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => context.push(AppRouter.login),
                    child: const Text('Log In'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () async {
                      await TokenStorage().clearToken();
                      await GuestSessionService().enterGuestSession();
                      if (context.mounted) context.go(AppRouter.home);
                    },
                    child: const Text('Continue as Guest'),
                  ),
                  const SizedBox(height: 14),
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

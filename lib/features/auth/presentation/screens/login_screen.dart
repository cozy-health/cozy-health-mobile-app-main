import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../widgets/protected_signin.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../core/api/api_exceptions.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/api/auth_token_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/services/guest_session_service.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/auth_service.dart';
import '../widgets/auth_ui.dart';
import '../widgets/google_auth_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _stayLoggedIn = false;
  bool _opening = false;
  bool _isLoading = false;
  bool _googleLoading = false;
  bool _biometricAvailable = false;
  bool _biometricLoading = false;
  bool get _busy => _isLoading || _googleLoading || _biometricLoading;
  String? _emailError;
  String? _passwordError;
  String? _signInError;
  String? _biometricError;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_clearErrors);
    _passwordController.addListener(_clearErrors);
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    try {
      final auth = LocalAuthentication();
      final types = await auth.getAvailableBiometrics();
      final token = await AuthTokenService.getToken();
      final supported = await auth.isDeviceSupported();
      if (mounted) {
        setState(
          () => _biometricAvailable =
              supported &&
              types.isNotEmpty &&
              token != null &&
              token.isNotEmpty,
        );
      }
    } catch (_) {
      // Devices without configured biometrics use the existing sign-in options.
    }
  }

  void _clearErrors() {
    setState(() {
      _emailError = null;
      _passwordError = null;
      _signInError = null;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _signInError = null;
      _emailError = email.contains('@') ? null : 'Enter a valid email.';
      _passwordError = password.isNotEmpty ? null : 'Enter your password.';
    });

    if (_emailError != null || _passwordError != null) return;

    setState(() => _isLoading = true);

    try {
      final completed = await runProtectedSignIn(
        context,
        _authService,
        () => _authService.login(
          email: email,
          password: password,
          stayLoggedIn: _stayLoggedIn,
        ),
        clearSecrets: _passwordController.clear,
      );
      if (completed == null) return;
      if (!mounted) return;

      TextInput.finishAutofillContext();
      setState(() => _opening = true);
      await GuestSessionService().exitGuestSession();
      if (!mounted) return;
      context.go(AppRouter.home);
    } on AuthLocalDataException catch (e) {
      if (mounted) setState(() => _signInError = e.message);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        final message = e.message.toLowerCase();
        if (e is ApiAuthException ||
            message.contains('password') ||
            message.contains('credential')) {
          _passwordError = 'Check your email and password and try again.';
        } else {
          _signInError = switch (e) {
            ApiSecureConnectionException() =>
              'This build cannot establish a secure connection. Install the latest test build.',
            ApiRateLimitException() =>
              'Too many attempts. Please wait and try again.',
            _ => "Couldn't log in. Try again.",
          };
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _signInError = "Couldn't connect. Try again.");
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _opening = false;
        });
      }
    }
  }

  Future<void> _loginWithBiometric() async {
    if (_busy || !_biometricAvailable) return;
    setState(() {
      _biometricLoading = true;
      _biometricError = null;
    });
    final auth = LocalAuthentication();

    try {
      final canCheck = await auth.canCheckBiometrics;
      final isSupported = await auth.isDeviceSupported();

      if (!canCheck || !isSupported) {
        if (!mounted) return;
        final isApple =
            Theme.of(context).platform == TargetPlatform.iOS ||
            Theme.of(context).platform == TargetPlatform.macOS;
        setState(() {
          _biometricError = isApple
              ? "Face ID or Touch ID isn't set up on this device."
              : "Biometric sign-in isn't set up on this device.";
        });
        return;
      }

      final authenticated = await auth.authenticate(
        localizedReason: 'Log in to Cozy Health',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (!authenticated) return;

      final token = await AuthTokenService.getToken();

      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() => _biometricError = 'Log in with your password first.');
        return;
      }

      await _authService.resumeStoredSession();
      await TokenStorage().setSessionPersistence(
        _stayLoggedIn,
        expectedGeneration: TokenStorage.generation,
      );
      await GuestSessionService().exitGuestSession();
      if (mounted) {
        context.go(AppRouter.home);
      }
    } catch (e) {
      debugPrint('Biometric error: details withheld.');
      if (!mounted) return;
      setState(() => _biometricError = "Couldn't use biometrics. Try again.");
    } finally {
      if (mounted) setState(() => _biometricLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_opening) {
      return const AuthScaffold(
        title: 'A moment for yourself.',
        subtitle: 'Getting your space ready…',
        showBack: false,
        children: [
          SkeletonLoader(height: 180),
          SizedBox(height: 16),
          LinearProgressIndicator(semanticsLabel: 'Opening Cozy'),
        ],
      );
    }
    final w = context.cozyColors.wellness;

    return AuthScaffold(
      pinFooter: true,
      title: 'Welcome back',
      subtitle: "It's good to see you again.",
      footer: AuthFooterLink(
        text: 'New here?',
        action: 'Create an account',
        onTap: () => context.go(AppRouter.createAccount),
      ),
      children: [
        AuthTextField(
          label: 'Email',
          hint: 'you@example.com',
          error: _emailError,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          enabled: !_busy,
        ),
        const SizedBox(height: 14),
        AuthTextField(
          label: 'Password',
          hint: 'Your password',
          error: _passwordError,
          controller: _passwordController,
          obscure: true,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_busy) _login();
          },
          enabled: !_busy,
        ),
        const SizedBox(height: 8),
        Flex(
          direction: MediaQuery.textScalerOf(context).scale(14) > 18
              ? Axis.vertical
              : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              fit: MediaQuery.textScalerOf(context).scale(14) > 18
                  ? FlexFit.loose
                  : FlexFit.tight,
              child: AuthSelectionRow(
                key: const ValueKey('auth-stay-logged-in'),
                label: 'Stay logged in',
                value: _stayLoggedIn,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _stayLoggedIn = value),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: _busy
                  ? null
                  : () => context.push(AppRouter.forgotPassword),
              child: Text(
                'Forgot password?',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 14,
                  letterSpacing: 0,
                  color: wellnessAccentInk(
                    context,
                    background: context.cozyColors.wellness.canvas(
                      Theme.of(context).brightness,
                      MediaQuery.highContrastOf(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_signInError case final message?) ...[
          SizedBox(height: context.cozyColors.wellness.small),
          Semantics(
            liveRegion: true,
            child: InlineMessage(
              type: AuthMessageType.error,
              text: message,
              panel: true,
            ),
          ),
        ],
        SizedBox(height: w.gap),
        AuthPrimaryButton(
          text: 'Log in',
          onPressed: _busy ? null : _login,
          isLoading: _isLoading,
          loadingText: 'Signing in…',
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Divider(color: Theme.of(context).dividerColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or',
                style: AppTextStyles.body2.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ),
            Expanded(child: Divider(color: Theme.of(context).dividerColor)),
          ],
        ),
        const SizedBox(height: 14),
        GoogleAuthButton(
          enabled: !_busy,
          stayLoggedIn: _stayLoggedIn,
          onLoadingChanged: (value) => setState(() => _googleLoading = value),
        ),
        if (_biometricAvailable) const SizedBox(height: 14),
        if (_biometricAvailable)
          AuthPrimaryButton(
            isLoading: _biometricLoading,
            text: 'Log in with biometrics',
            isOutlined: true,
            onPressed: _busy ? null : _loginWithBiometric,
          ),
        if (_biometricError case final message?)
          Semantics(
            liveRegion: true,
            child: InlineMessage(type: AuthMessageType.error, text: message),
          ),
      ],
    );
  }
}

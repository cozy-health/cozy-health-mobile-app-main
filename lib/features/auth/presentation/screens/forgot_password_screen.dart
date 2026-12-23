import '../../../../core/widgets/password_validation.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/app_scroll_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exceptions.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/auth_service.dart';
import '../widgets/auth_ui.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  int _step = 0;
  bool _isLoading = false;
  String? _emailError;
  String? _otpError;
  String? _passwordError;
  String? _confirmError;
  String? _requestError;
  String? _resetError;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _clearErrors() {
    _emailError = null;
    _otpError = null;
    _passwordError = null;
    _confirmError = null;
    _requestError = null;
    _resetError = null;
  }

  Future<void> _sendCode() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    setState(() {
      _clearErrors();
      _emailError = email.contains('@')
          ? null
          : "That email doesn't look quite right.";
    });
    if (_emailError != null) return;

    setState(() => _isLoading = true);

    try {
      await _authService.forgotPassword(email);
      if (!mounted) return;
      _otpController.clear();
      setState(() => _step = 1);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _requestError = e is ApiRateLimitException
            ? 'Too many requests. Please wait and try again.'
            : "Couldn't send a reset code. Try again.";
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _requestError = "Couldn't connect. Try again.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _editCode({String? error}) {
    _otpController.clear();
    setState(() {
      _clearErrors();
      _otpError = error;
      _step = 1;
    });
  }

  void _verifyCode() {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    if (_otpController.text.length != 6) {
      setState(() => _otpError = "That code doesn't look complete yet.");
      return;
    }
    setState(() {
      _clearErrors();
      _step = 2;
    });
  }

  Future<void> _resetPassword() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    final password = _passwordController.text;
    setState(() {
      _clearErrors();
      _passwordError = PasswordValidation.isStrong(password)
          ? null
          : 'This password does not meet all the rules yet.';
      _confirmError = _confirmController.text == password
          ? null
          : "Passwords don't match yet.";
    });
    if (_passwordError != null || _confirmError != null) return;

    setState(() => _isLoading = true);

    try {
      await _authService.resetPassword(
        email: _emailController.text.trim(),
        otp: _otpController.text.trim(),
        newPassword: password,
      );
      if (!mounted) return;
      TextInput.finishAutofillContext();
      setState(() => _step = 3);
    } on ApiException catch (e) {
      if (!mounted) return;
      // The reset endpoint uses HTTP 400 for rejected or expired codes.
      if (e.statusCode == 400 ||
          (e is ApiValidationException && e.fieldErrors.containsKey('token'))) {
        _editCode(
          error:
              'That code is invalid or expired. Enter it again or request a new one.',
        );
        return;
      }
      setState(() {
        if (e is ApiValidationException &&
            e.fieldErrors.containsKey('password')) {
          _passwordError = e.fieldErrors['password']?.firstOrNull;
        }
        _resetError = _passwordError != null
            ? null
            : e is ApiRateLimitException
            ? 'Too many attempts. Please wait and try again.'
            : "Couldn't update your password. Try again.";
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _resetError = "Couldn't connect. Try again.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 3) return _Success(onLogin: () => context.go(AppRouter.login));

    final tokens = context.cozyColors.wellness;
    final requestError = _requestError;
    final resetError = _resetError;

    Widget inlineError(String message) => Semantics(
      liveRegion: true,
      child: InlineMessage(type: AuthMessageType.error, text: message),
    );

    final title = switch (_step) {
      0 => 'Reset your password',
      1 => 'Check your email',
      _ => 'Choose a new password',
    };
    final subtitle = switch (_step) {
      0 => "Enter your email and we'll send you a code to reset it.",
      1 =>
        'If an account exists for this email, we’ve sent a reset code. Enter it below.',
      _ => '',
    };

    return AuthScaffold(
      title: title,
      subtitle: subtitle,
      onBack: _step == 0
          ? null
          : () {
              if (_isLoading) return;
              if (_step == 2) {
                _editCode();
              } else {
                setState(() {
                  _clearErrors();
                  _step = 0;
                });
              }
            },
      footer: _step == 0
          ? AuthFooterLink(
              text: 'Remembered it?',
              action: 'Log In',
              onTap: () => context.go(AppRouter.login),
            )
          : null,
      children: [
        if (_step == 0) ...[
          AuthTextField(
            label: 'Email',
            hint: 'you@example.com',
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (!_isLoading) _sendCode();
            },
            error: _emailError,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            enabled: !_isLoading,
          ),
          if (requestError != null) ...[
            SizedBox(height: tokens.small),
            inlineError(requestError),
          ],
          const SizedBox(height: 32),
          AuthPrimaryButton(
            text: 'Send Code',
            onPressed: _isLoading ? null : _sendCode,
            isLoading: _isLoading,
            loadingText: 'Sending code…',
          ),
        ],
        if (_step == 1) ...[
          Text(
            'Six-digit email code',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          SizedBox(height: tokens.small),
          Center(
            child: AuthOtpInput(
              controller: _otpController,
              hasError: _otpError != null,
              enabled: !_isLoading,
            ),
          ),
          if (_otpError != null) ...[
            const SizedBox(height: 12),
            inlineError(_otpError!),
          ],
          const SizedBox(height: 32),
          Center(
            child: TextButton(
              onPressed: _isLoading ? null : _sendCode,
              child: Text(
                'Resend code',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: wellnessAccentInk(
                    context,
                    background: context.cozyColors.wellness.canvas(
                      Theme.of(context).brightness,
                      MediaQuery.highContrastOf(context),
                    ),
                  ),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          if (requestError != null) ...[
            SizedBox(height: tokens.small),
            inlineError(requestError),
          ],
          const SizedBox(height: 32),
          AuthPrimaryButton(
            text: 'Continue',
            onPressed: _isLoading ? null : _verifyCode,
          ),
          const SizedBox(height: 24),
          AuthFooterLink(
            text: 'Wrong email?',
            action: 'Change it',
            onTap: () {
              if (_isLoading) return;
              setState(() {
                _clearErrors();
                _step = 0;
              });
            },
          ),
        ],
        if (_step == 2) ...[
          AuthTextField(
            label: 'New Password',
            autofillHints: const [AutofillHints.newPassword],
            error: _passwordError,
            controller: _passwordController,
            onChanged: (_) => setState(() {}),
            obscure: true,
            enabled: !_isLoading,
          ),
          const SizedBox(height: 12),
          PasswordValidation(password: _passwordController.text),
          const SizedBox(height: 24),
          AuthTextField(
            label: 'Confirm New Password',
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (!_isLoading) _resetPassword();
            },
            error: _confirmError,
            controller: _confirmController,
            obscure: true,
            enabled: !_isLoading,
          ),
          if (resetError != null) ...[
            SizedBox(height: tokens.small),
            inlineError(resetError),
          ],
          const SizedBox(height: 32),
          AuthPrimaryButton(
            text: 'Reset Password',
            onPressed:
                _isLoading ||
                    !PasswordValidation.isStrong(_passwordController.text)
                ? null
                : _resetPassword,
            isLoading: _isLoading,
            loadingText: 'Saving password…',
          ),
          AuthFooterLink(
            text: 'Need a different code?',
            action: 'Change code',
            onTap: () {
              if (!_isLoading) _editCode();
            },
          ),
        ],
      ],
    );
  }
}

class _Success extends StatelessWidget {
  final VoidCallback onLogin;

  const _Success({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AppScrollBody(
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check,
                    color: wellnessAccentInk(context),
                    size: 44,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Password updated',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading1.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Your password has been reset. Log in with your new one.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const Spacer(),
                AuthPrimaryButton(text: 'Back to Log In', onPressed: onLogin),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

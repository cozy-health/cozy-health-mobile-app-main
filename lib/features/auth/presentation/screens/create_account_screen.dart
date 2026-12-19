import '../widgets/protected_signin.dart';
import '../../../../core/widgets/analytics_opt_in.dart';
import '../../../../core/services/usage_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exceptions.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/routing/app_router.dart';
import '../../data/auth_service.dart';
import '../widgets/auth_ui.dart';
import '../widgets/google_auth_button.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _agreeToTerms = false;
  bool _isLoading = false;
  bool _googleLoading = false;
  bool get _busy => _isLoading || _googleLoading;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _termsError;
  String? _submissionError;

  bool get _isFormValid {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    return _nameController.text.trim().isNotEmpty &&
        email.contains('@') &&
        password.length >= 8 &&
        _confirmController.text == password &&
        _agreeToTerms;
  }

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_clearLiveErrors);
    _emailController.addListener(_clearLiveErrors);
    _passwordController.addListener(_clearLiveErrors);
    _confirmController.addListener(_clearLiveErrors);
  }

  void _clearLiveErrors() {
    setState(() {
      _emailError = null;
      _nameError = null;
      _passwordError = null;
      _confirmError = null;
      _termsError = null;
      _submissionError = null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _submissionError = null;
      _nameError = name.isNotEmpty ? null : 'Enter your name.';
      _emailError = email.contains('@')
          ? null
          : "That email doesn't look quite right.";
      _passwordError = password.length >= 8
          ? null
          : 'Passwords need at least 8 characters.';
      _confirmError = _confirmController.text == password
          ? null
          : "Passwords don't match yet.";
      _termsError = _agreeToTerms
          ? null
          : 'Please agree to the Terms and Privacy Policy to continue.';
    });

    if (_emailError != null ||
        _nameError != null ||
        _passwordError != null ||
        _confirmError != null ||
        _termsError != null) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      await UsageAnalytics.instance.track('signup_started');
      if (!mounted) return;
      final completed = await runProtectedSignIn(
        context,
        _authService,
        () => _authService.register(
          firstname: name,
          lastname: '',
          email: email,
          password: password,
          confirmPassword: _confirmController.text,
        ),
        clearSecrets: () {
          _passwordController.clear();
          _confirmController.clear();
        },
      );
      if (completed == null) return;
      await UsageAnalytics.instance.track('signup_completed');
      if (!mounted) return;
      TextInput.finishAutofillContext();
      context.go(AppRouter.congratulations);
    } on ApiException catch (e) {
      if (!mounted) return;
      final fields = e is ApiValidationException
          ? e.fieldErrors
          : const <String, List<String>>{};
      setState(() {
        _nameError = fields['name']?.firstOrNull;
        _emailError = fields['email']?.firstOrNull;
        _passwordError = fields['password']?.firstOrNull;
        _confirmError = fields['password_confirmation']?.firstOrNull;
        if (_emailError == null &&
            (e.message.toLowerCase().contains('already registered') ||
                e.message.toLowerCase().contains(
                  'email has already been taken',
                ))) {
          _emailError = 'An account already exists with this email.';
        }
        if (_nameError == null &&
            _emailError == null &&
            _passwordError == null &&
            _confirmError == null) {
          _submissionError = e is ApiRateLimitException
              ? 'Too many attempts. Please wait and try again.'
              : "Couldn't create your account. Try again.";
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _submissionError = "Couldn't connect. Try again.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wellness = context.cozyColors.wellness;
    final legalStyle = TextButton.styleFrom(
      foregroundColor: wellnessAccentInk(
        context,
        background: wellness.canvas(
          Theme.of(context).brightness,
          MediaQuery.highContrastOf(context),
        ),
      ),
      minimumSize: Size(wellness.touch, wellness.touch),
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
    );
    return AuthScaffold(
      eyebrow: 'A LITTLE ABOUT YOU',
      title: 'Create your account.',
      subtitle: "Let's start with the basics.",
      footer: AuthFooterLink(
        text: 'Already have an account?',
        action: 'Log In',
        onTap: () => context.go(AppRouter.login),
      ),
      children: [
        AuthTextField(
          label: 'Full Name',
          hint: 'Your full name',
          autofillHints: const [AutofillHints.name],
          error: _nameError,
          controller: _nameController,
          enabled: !_busy,
        ),
        const SizedBox(height: 16),
        AuthTextField(
          label: 'Email',
          hint: 'you@example.com',
          helper: 'For account and security messages.',
          error: _emailError,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          enabled: !_busy,
        ),
        const SizedBox(height: 16),
        AuthTextField(
          label: 'Password',
          hint: 'At least 8 characters',
          error: _passwordError,
          controller: _passwordController,
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          enabled: !_busy,
        ),
        const SizedBox(height: 12),
        PasswordStrengthBar(password: _passwordController.text),
        const SizedBox(height: 16),
        AuthTextField(
          label: 'Confirm Password',
          hint: 'Re-enter your password',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_busy && _isFormValid) _submit();
          },
          error: _confirmError,
          controller: _confirmController,
          autofillHints: const [AutofillHints.newPassword],
          obscure: true,
          enabled: !_busy,
        ),
        const SizedBox(height: 16),
        AuthSelectionRow(
          key: const ValueKey('auth-terms-consent'),
          label: 'I agree to the Terms and Privacy Policy.',
          value: _agreeToTerms,
          onChanged: _busy
              ? null
              : (value) => setState(() {
                  _agreeToTerms = value;
                  _termsError = null;
                }),
        ),
        if (_termsError case final message?) ...[
          SizedBox(height: wellness.small),
          Semantics(
            liveRegion: true,
            child: InlineMessage(type: AuthMessageType.warning, text: message),
          ),
        ],
        Wrap(
          spacing: wellness.section,
          children: [
            TextButton(
              style: legalStyle,
              onPressed: () => context.push(AppRouter.legalTerms),
              child: const Text('Terms of Use'),
            ),
            TextButton(
              style: legalStyle,
              onPressed: () => context.push(AppRouter.legalPrivacy),
              child: const Text('Privacy Policy'),
            ),
          ],
        ),
        const AnalyticsOptIn(),
        if (_submissionError case final message?) ...[
          SizedBox(height: wellness.small),
          Semantics(
            liveRegion: true,
            child: InlineMessage(type: AuthMessageType.error, text: message),
          ),
        ],
        const SizedBox(height: 16),
        AuthPrimaryButton(
          text: 'Create Account',
          loadingText: 'Creating account…',
          onPressed: _busy || !_isFormValid ? null : _submit,
          isLoading: _isLoading,
          disabledHint:
              'To continue, fill in every field, use matching passwords and agree to the Terms.',
        ),
        const SizedBox(height: 16),
        const Center(child: Text('or')),
        const SizedBox(height: 16),
        GoogleAuthButton(
          enabled: !_busy,
          onLoadingChanged: (value) => setState(() => _googleLoading = value),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

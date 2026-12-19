import 'protected_signin.dart';
import 'auth_ui.dart';
import '../../../../core/theme/cozy_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_exceptions.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/google_sign_in_button.dart';
import '../../data/auth_service.dart';
import '../../data/google_auth_service.dart';

class GoogleAuthButton extends StatefulWidget {
  final bool enabled;
  final bool iconOnly;
  final bool stayLoggedIn;
  final ValueChanged<bool>? onLoadingChanged;
  final VoidCallback? onSuccess;
  final GoogleAuthService? googleAuthService;
  final AuthService? authService;
  const GoogleAuthButton({
    super.key,
    this.enabled = true,
    this.iconOnly = false,
    this.stayLoggedIn = true,
    this.onLoadingChanged,
    this.onSuccess,
    this.googleAuthService,
    this.authService,
  });
  @override
  State<GoogleAuthButton> createState() => _GoogleAuthButtonState();
}

class _GoogleAuthButtonState extends State<GoogleAuthButton> {
  bool _loading = false;
  String? _error;
  late final _google = widget.googleAuthService ?? GoogleAuthService();
  late final _auth = widget.authService ?? AuthService();

  Future<void> _signIn() async {
    if (_loading || !widget.enabled) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    widget.onLoadingChanged?.call(true);
    try {
      final outcome = await _google.signIn();
      if (!mounted || outcome.result == GoogleSignInResult.cancelled) return;
      if (outcome.result == GoogleSignInResult.error) {
        _showError(outcome.errorMessage ?? 'Google Sign-In failed.');
        return;
      }
      final token = outcome.idToken;
      if (token == null || token.isEmpty) {
        _showError('Google did not return an ID token. Please try again.');
        return;
      }
      final completed = await runProtectedSignIn(
        context,
        _auth,
        () => _auth.loginWithGoogle(
          token,
          stayLoggedIn: widget.stayLoggedIn,
          identityHint: outcome.identityHint,
        ),
      );
      if (completed == null) return;
      if (!mounted) return;
      if (widget.onSuccess != null) {
        widget.onSuccess!();
      } else {
        if (mounted) {
          context.go(AppRouter.home);
        }
      }
    } on AuthLocalDataException catch (error) {
      if (mounted) _showError(error.message);
    } on ApiException catch (error) {
      if (mounted) {
        _showError(error.message);
      }
    } catch (_) {
      if (mounted) {
        _showError('Unable to sign in. Check your connection and try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        widget.onLoadingChanged?.call(false);
      }
    }
  }

  void _showError(String message) => setState(() => _error = message);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GoogleSignInButton(
        iconOnly: widget.iconOnly,
        isLoading: _loading,
        onPressed: widget.enabled && !_loading ? _signIn : null,
      ),
      if (_error case final message?) ...[
        SizedBox(height: context.cozyColors.wellness.small),
        Semantics(
          liveRegion: true,
          child: InlineMessage(type: AuthMessageType.error, text: message),
        ),
      ],
    ],
  );
}

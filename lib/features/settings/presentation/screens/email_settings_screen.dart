import '../../../../core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/widgets/wellness_panel.dart';

class EmailSettingsScreen extends StatefulWidget {
  const EmailSettingsScreen({super.key});
  @override
  State<EmailSettingsScreen> createState() => _EmailSettingsScreenState();
}

class _EmailSettingsScreenState extends State<EmailSettingsScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  bool _codeSent = false;
  bool _verified = false;
  String? _status;
  Future<void> _request(bool verify) async {
    if (_busy) return;
    if (verify && !RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) {
      setState(() => _status = 'Enter the six-digit code from your email.');
      return;
    }
    setState(() => _busy = true);
    final generation = TokenStorage.generation;
    try {
      final response = await ApiClient().post(
        verify
            ? '/auth/email-verification/verify'
            : '/auth/email-verification/resend',
        data: verify ? {'code': _code.text.trim()} : null,
      );
      if (mounted && generation == TokenStorage.generation) {
        setState(() {
          _codeSent = true;
          _verified = verify;
          _status =
              response.data['message']?.toString() ??
              (verify
                  ? 'Your email is verified.'
                  : 'Check your email for the code.');
        });
      }
    } catch (_) {
      if (mounted && generation == TokenStorage.generation) {
        setState(
          () => _status =
              'Could not complete verification. Check the code or request a new one and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = LocalDbService().getUserProfile()?.email;
    return Scaffold(
      appBar: AppBar(title: const Text('Email')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(pageGutter),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: theme.colorScheme.primary.withValues(
                          alpha: .12,
                        ),
                        child: Icon(
                          _verified
                              ? Icons.mark_email_read_outlined
                              : Icons.mail_outline,
                          size: 44,
                          color: wellnessAccentInk(context),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Confirm your email',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        email == null
                            ? 'Sign in to view your email.'
                            : 'We send a code to $email.',
                        textAlign: TextAlign.center,
                      ),
                      if (_codeSent && !_verified) ...[
                        const SizedBox(height: 16),
                        TextField(
                          controller: _code,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'Verification code',
                          ),
                        ),
                      ],
                      if (_status != null) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(_status!, textAlign: TextAlign.center),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (!_verified)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 60,
                      child: FilledButton(
                        onPressed: _busy ? null : () => _request(_codeSent),
                        child: Text(_codeSent ? 'Verify email' : 'Send code'),
                      ),
                    ),
                    if (_codeSent)
                      TextButton(
                        onPressed: _busy ? null : () => _request(false),
                        child: const Text('Resend code'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

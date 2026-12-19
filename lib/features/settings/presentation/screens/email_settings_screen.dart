import '../../../../core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/storage/token_storage.dart';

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Email verification')),
    body: ListView(
      padding: const EdgeInsets.all(pageGutter),
      children: [
        Text(
          LocalDbService().getUserProfile()?.email ??
              'Sign in to view your email.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Verification is for your registered email. Changing your email address is not available here yet.',
        ),
        if (_codeSent && !_verified)
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            decoration: const InputDecoration(labelText: 'Verification code'),
          ),
        const SizedBox(height: 12),
        if (!_verified)
          FilledButton(
            onPressed: _busy ? null : () => _request(_codeSent),
            child: Text(_codeSent ? 'Verify email' : 'Send code'),
          ),
        if (_codeSent && !_verified)
          TextButton(
            onPressed: _busy ? null : () => _request(false),
            child: const Text('Resend code'),
          ),
        if (_status != null) Semantics(liveRegion: true, child: Text(_status!)),
      ],
    ),
  );
}

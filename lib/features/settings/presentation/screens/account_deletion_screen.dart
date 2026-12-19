import '../../../../core/widgets/motion_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../auth/data/account_deletion_service.dart';

class AccountDeletionScreen extends StatefulWidget {
  const AccountDeletionScreen({super.key, this.service});
  final AccountDeletionService? service;

  @override
  State<AccountDeletionScreen> createState() => _AccountDeletionScreenState();
}

class _AccountDeletionScreenState extends State<AccountDeletionScreen> {
  late final _service = widget.service ?? AccountDeletionService();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidden = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete({required bool google}) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final confirmed = await confirmWellnessAction(
      context,
      title: 'Delete your account?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      if (google) {
        if (!await _service.deleteWithGoogle()) return;
      } else {
        await _service.deleteWithPassword(_password.text);
      }
      router.go(AppRouter.welcome);
      messenger.showSnackBar(
        const SnackBar(content: Text('Your account was deleted.')),
      );
    } on AccountDeletionException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(w.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const Text(
              'Your account, profile, check-ins and journal entries will be deleted straight away. This cannot be undone. Records we must keep by law are explained in the Privacy Policy.',
            ),
            SizedBox(height: w.gap),
            const Text(
              'A store subscription is billed by Apple or Google and keeps running until you cancel it there.',
            ),
            SizedBox(height: w.gap),
            AppButton(
              text: 'Manage subscription',
              role: AppButtonRole.secondary,
              onPressed: _busy
                  ? null
                  : () => context.push(AppRouter.cancelSubscription),
            ),
            SizedBox(height: w.section),
            Text('Confirm it is you', style: theme.textTheme.titleMedium),
            SizedBox(height: w.small),
            TextField(
              key: const ValueKey('delete-password'),
              controller: _password,
              enabled: !_busy,
              obscureText: _hidden,
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: 'Your password',
                suffixIcon: IconButton(
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  icon: Icon(_hidden ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
            ),
            SizedBox(height: w.gap),
            Reveal(
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: EdgeInsets.only(bottom: w.gap),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _error ?? '',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            AppButton(
              text: 'Delete my account',
              role: AppButtonRole.destructive,
              isLoading: _busy,
              onPressed: _busy || _password.text.isEmpty
                  ? null
                  : () => _delete(google: false),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => context.push(AppRouter.forgotPassword),
              child: const Text('No password? Set one with Forgot password'),
            ),
            SizedBox(height: w.section),
            const Text('Signed up with Google? Use this instead.'),
            SizedBox(height: w.small),
            AppButton(
              text: 'Confirm with Google and delete',
              role: AppButtonRole.secondary,
              onPressed: _busy ? null : () => _delete(google: true),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:cozy_health/core/config/subscription_config.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion_widgets.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/wellness_panel.dart';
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

    final router = GoRouter.of(context);
    try {
      if (google) {
        if (!await _service.deleteWithGoogle()) return;
      } else {
        await _service.deleteWithPassword(_password.text);
      }
      router.go(AppRouter.welcome);
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.success('Your account was deleted.'),
        );
      }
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
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: EdgeInsets.all(w.page),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'This cannot be undone',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                        SizedBox(height: w.small),
                        const Text(
                          'Your account, profile, check-ins and journal entries will be deleted straight away. Records we must keep by law are explained in the Privacy Policy.',
                        ),
                        SizedBox(height: w.gap),
                        if (SubscriptionConfig.enabled) ...[
                          WellnessPanel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'A store subscription is billed by Apple or Google and keeps running until you cancel it there.',
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => context.push(
                                          AppRouter.cancelSubscription,
                                        ),
                                  child: const Text('Manage subscription'),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: w.gap),
                        ],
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
                              tooltip: _hidden
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _hidden
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () =>
                                  setState(() => _hidden = !_hidden),
                            ),
                          ),
                        ),
                        Reveal(
                          child: _error == null
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: EdgeInsets.only(top: w.gap),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      _error ?? '',
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => context.push(AppRouter.forgotPassword),
                          child: const Text(
                            'No password? Set one with Forgot password',
                          ),
                        ),
                        TextButton(
                          onPressed: _busy ? null : () => _delete(google: true),
                          child: const Text('Confirm with Google and delete'),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: w.section),
                        AppButton(
                          text: 'Delete my account',
                          role: AppButtonRole.destructive,
                          isLoading: _busy,
                          onPressed: _busy || _password.text.isEmpty
                              ? null
                              : () => _delete(google: false),
                        ),
                        TextButton(
                          onPressed: _busy ? null : () => context.pop(),
                          child: const Text('Keep my account'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

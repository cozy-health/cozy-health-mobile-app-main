import '../../../../core/storage/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/personalization_service.dart';
import '../../../../core/widgets/app_button.dart';

class CongratulationsScreen extends StatefulWidget {
  const CongratulationsScreen({super.key});
  @override
  State<CongratulationsScreen> createState() => _CongratulationsScreenState();
}

class _CongratulationsScreenState extends State<CongratulationsScreen> {
  final _generation = TokenStorage.generation;
  bool _busy = false;
  bool _failed = false;

  Future<void> _continue() async {
    if (_busy || _generation != TokenStorage.generation) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final personalized = await PersonalizationService()
          .hasCompletedPersonalization();
      if (mounted && _generation == TokenStorage.generation) {
        context.go(
          personalized ? AppRouter.preparingCozy : AppRouter.personalization,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 60,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 22),
                Text(
                  'Your account is ready',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                const Text(
                  'You can set up your preferences at your own pace.',
                  textAlign: TextAlign.center,
                ),
                if (_failed) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Could not open setup. Please try again.',
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                AppButton(
                  text: _failed ? 'Try again' : 'Continue',
                  isLoading: _busy,
                  onPressed: _busy ? null : _continue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/personalization_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton_loader.dart';

class PreparingCozyScreen extends StatefulWidget {
  const PreparingCozyScreen({super.key});

  @override
  State<PreparingCozyScreen> createState() => _PreparingCozyScreenState();
}

class _PreparingCozyScreenState extends State<PreparingCozyScreen> {
  final _generation = TokenStorage.generation;
  late Future<bool> _preferences;

  @override
  void initState() {
    super.initState();
    _preferences = _load();
  }

  Future<bool> _load() =>
      PersonalizationService().hasCompletedPersonalization();

  void _continue(String route) {
    if (_generation == TokenStorage.generation) context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: FutureBuilder<bool>(
              future: _preferences,
              builder: (context, snapshot) {
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                final ready = snapshot.data == true;
                return ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  children: [
                    if (ready) ...[
                      Icon(
                        Icons.check_circle_outline,
                        size: 60,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      loading
                          ? 'Making Cozy feel like you.'
                          : ready
                          ? 'Your space is ready'
                          : 'Finish setting up Cozy',
                      style: theme.textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      loading
                          ? 'Getting your space ready…'
                          : ready
                          ? 'Start with a check-in or explore at your own pace.'
                          : snapshot.hasError
                          ? 'Your preferences could not be checked.'
                          : 'You can review your preferences before you begin.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    if (loading)
                      const SkeletonLoader(height: 120)
                    else if (snapshot.hasError)
                      AppButton(
                        text: 'Try again',
                        onPressed: () => setState(() => _preferences = _load()),
                      )
                    else
                      AppButton(
                        text: ready ? 'Enter Cozy' : 'Continue setup',
                        onPressed: () => _continue(
                          ready ? AppRouter.home : AppRouter.personalization,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

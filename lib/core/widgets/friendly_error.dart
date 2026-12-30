import 'state_art.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../routing/app_router.dart';

class FriendlyError extends StatelessWidget {
  const FriendlyError({
    super.key,
    this.title = "We couldn't load your data",
    this.message = 'Check your connection and try again.',
    this.onRetry,
    this.failureCount = 1,
  });
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final int failureCount;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Center(child: StateArt(icon: Icons.wifi_rounded)),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
        if (failureCount >= 3)
          TextButton(
            onPressed: () => context.push(AppRouter.helpSupport),
            child: const Text('Help & Support'),
          ),
      ],
    ),
  );
}

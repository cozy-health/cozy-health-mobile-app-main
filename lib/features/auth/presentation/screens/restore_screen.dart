import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/services/restore_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/blocking_layout.dart';

class RestoreScreen extends StatefulWidget {
  const RestoreScreen({super.key, this.controller});
  final RestoreController? controller;
  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  RestoreController? _controller;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final settings = await LocalDbService().settingsBox();
    if (!mounted) return;
    final userId = settings.get('device_user_id')?.toString();
    if (widget.controller == null && userId == null) {
      context.go(AppRouter.login);
      return;
    }
    _controller = widget.controller ?? RestoreController(userId: userId!);
    _controller!.addListener(_update);
    setState(() {});
    unawaited(_controller!.run());
  }

  void _update() {
    if (mounted) setState(() {});
  }

  Future<void> _cancel() async {
    await _controller?.cancel();
    if (mounted) context.go(AppRouter.login);
  }

  Future<void> _continue({bool partial = false}) async {
    await _controller!.finish(acceptPartial: partial);
    if (mounted) context.go(AppRouter.home);
  }

  @override
  void dispose() {
    _controller?.removeListener(_update);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Builder(
          builder: (context) {
            final done = controller != null && !controller.busy;
            final failed = done && controller.failed.isNotEmpty;
            final restored = controller?.restored ?? 0;
            return BlockingLayout(
              title: failed
                  ? 'Some items did not restore'
                  : done
                  ? 'Welcome back'
                  : 'Restoring your data',
              message: failed
                  ? '$restored items are back. Still missing: ${controller.failed.join(', ')}.'
                  : done
                  ? '$restored items are back.'
                  : controller?.current ?? 'Getting ready',
              actions: [
                if (failed)
                  AppButton(
                    text: 'Try again',
                    onPressed: () => controller.run(retryOnly: true),
                  ),
                if (done)
                  AppButton(
                    text: failed
                        ? 'Continue with restored data'
                        : 'Continue to Home',
                    role: failed
                        ? AppButtonRole.tertiary
                        : AppButtonRole.primary,
                    onPressed: () => _continue(partial: failed),
                  ),
                TextButton(onPressed: _cancel, child: const Text('Cancel')),
              ],
              children: [
                if (!done) ...[
                  const SizedBox(height: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: .12),
                      value: controller?.progress ?? 0,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('$restored items'),
                  if (controller != null) ...[
                    const SizedBox(height: 16),
                    _RestoreChecklist(controller),
                  ],
                ],
                if (done && controller.unavailable.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Your next-of-kin contact is restored separately from your safety plan.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The records people care about, ticked as each one comes back.
class _RestoreChecklist extends StatelessWidget {
  const _RestoreChecklist(this.controller);
  final RestoreController controller;

  static const _names = {
    'Mood entries': 'Mood check-ins',
    'Journal entries': 'Journal entries',
    'Safety plan': 'Safety plan',
    'Conversations': 'Conversations',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final left = [
      for (final MapEntry(:key, :value) in _names.entries)
        if (!controller.isDone(key)) value,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(:key, :value) in _names.entries)
          if (controller.isDone(key))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.check, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(value)),
                ],
              ),
            ),
        if (left.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Still to come: ${left.join(', ')}',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

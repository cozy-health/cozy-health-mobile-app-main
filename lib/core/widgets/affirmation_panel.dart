import 'wellness_panel.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:go_router/go_router.dart';
import '../data/demo_mode.dart';
import '../routing/app_router.dart';
import '../services/affirmation_controller.dart';
import '../repositories/affirmation_repository.dart';
import '../theme/cozy_colors.dart';
import 'app_pressable.dart';
import 'skeleton_loader.dart';

class AffirmationPanel extends StatefulWidget {
  const AffirmationPanel({
    super.key,
    this.controller,
    this.compact = false,
    this.showReflection = false,
  });
  final AffirmationController? controller;
  final bool compact;
  final bool showReflection;
  @override
  State<AffirmationPanel> createState() => _AffirmationPanelState();
}

class _AffirmationPanelState extends State<AffirmationPanel>
    with WidgetsBindingObserver {
  late final _controller = widget.controller ?? AffirmationController.instance;
  late final bool _live =
      !DemoMode.instance.enabled || widget.controller != null;
  bool _attached = false;
  bool _reading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _readIfVisible();
  }

  void _readIfVisible() {
    if (_live &&
        _attached &&
        !_reading &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
        !widget.compact &&
        _controller.state.assignment != null &&
        _controller.state.status == AffirmationStatus.ready) {
      _reading = true;
      unawaited(
        AffirmationRepository()
            .markRead()
            .catchError((Object _) {})
            .whenComplete(() => _reading = false),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = _live && TickerMode.valuesOf(context).enabled;
    if (active && !_attached) {
      _attached = true;
      _controller.addListener(_changed);
      _controller.attach();
      _readIfVisible();
    } else if (!active && _attached) {
      _attached = false;
      _controller.removeListener(_changed);
      _controller.detach();
    }
  }

  void _changed() {
    _readIfVisible();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_attached) {
      _controller.removeListener(_changed);
      _controller.detach();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = _live ? _controller.state : const AffirmationState();
    final label = _live ? _controller.label : 'General encouragement';
    if (state.status == AffirmationStatus.loading && state.assignment == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonLoader(height: 24),
          SizedBox(height: 16),
          SkeletonLoader(height: 96),
        ],
      );
    }
    if (widget.showReflection && !widget.compact) return _page(context, state);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...[
          Text(
            'TODAY’S AFFIRMATION',
            style: Theme.of(context).textTheme.labelMedium,
            textAlign: TextAlign.start,
          ),
          const SizedBox(height: 12),
        ],
        Text(
          state.text,
          key: const Key('affirmation-body'),
          textAlign: TextAlign.start,
          style: widget.compact
              ? Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  height: 1.4,
                )
              : Theme.of(context).textTheme.headlineSmall,
        ),
        ...[
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
        if (state.status == AffirmationStatus.loading) ...[
          const SizedBox(height: 8),
          const Text('Refreshing affirmation…'),
        ],
        if (state.canRetry) ...[
          const SizedBox(height: 8),
          Text(
            state.status == AffirmationStatus.empty
                ? 'No assigned affirmations are available right now.'
                : 'Could not refresh your affirmation.',
          ),
          TextButton(
            onPressed: () => _controller.refresh(force: true),
            child: const Text('Try again'),
          ),
        ],
        if (widget.compact)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Take a moment with these words  →'),
          ),
      ],
    );
    final t = context.cozyColors.wellness;
    final box = BoxDecoration(
      color: t.reminder(Theme.of(context).brightness),
      border: Border.all(
        color: MediaQuery.highContrastOf(context)
            ? Theme.of(context).colorScheme.onSurface
            : Theme.of(context).colorScheme.outlineVariant,
        width: MediaQuery.highContrastOf(context) ? 2 : 1,
      ),
      borderRadius: BorderRadius.circular(t.radius),
    );
    if (!widget.compact) {
      return Container(
        padding: EdgeInsets.all(t.gap),
        decoration: box,
        child: content,
      );
    }
    return AppPressable(
      key: const Key('home-affirmation-card'),
      label: 'Open daily affirmation',
      onPressed: () => context.push(AppRouter.dailyAffirmation),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(t.gap),
        decoration: box,
        child: content,
      ),
    );
  }

  Widget _page(BuildContext context, AffirmationState state) {
    final theme = Theme.of(context);
    final label = _live ? _controller.label : 'General encouragement';
    final heading = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '“${state.text}”',
                  key: const Key('affirmation-body'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 30,
                    height: 1.3,
                  ),
                ),
                if (label != 'Your affirmation') ...[
                  const SizedBox(height: 12),
                  Text(label, style: theme.textTheme.bodySmall),
                ],
                if (state.status == AffirmationStatus.loading) ...[
                  const SizedBox(height: 8),
                  const Text('Refreshing affirmation…'),
                ],
                if (state.canRetry) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.status == AffirmationStatus.empty
                        ? 'No assigned affirmations are available right now.'
                        : 'Could not refresh your affirmation.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => _controller.refresh(force: true),
                    child: const Text('Try again'),
                  ),
                ],
              ],
            ),
          ),
        ),
        Divider(height: 1, color: theme.colorScheme.outlineVariant),
        const SizedBox(height: 24),
        Text('Let this meet you where you are', style: heading),
        const SizedBox(height: 8),
        Text(
          state.reflection,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 24),
        Text('A small way to practice', style: heading),
        for (final (index, step) in const [
          'Take one comfortable breath.',
          'Read the affirmation slowly and choose a word that feels helpful today.',
          'What is one small, kind action you can take for yourself right now? It is okay if that action is simply pausing for a moment.',
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '${index + 1}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: wellnessAccentInk(context),
                    ),
                  ),
                ),
                Expanded(child: Text(step, style: theme.textTheme.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}

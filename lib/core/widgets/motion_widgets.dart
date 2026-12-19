import 'package:flutter/material.dart';

import '../utils/motion.dart';

// The app's small set of in-screen motions. Each one explains a change, and
// each one is instant when the person has asked for less motion.
const _quick = Duration(milliseconds: 200);

/// Fades content in when it first appears, or when [loading] finishes.
/// The tree shape never changes, so scroll position and typed text are kept.
class FadeIn extends StatefulWidget {
  const FadeIn({super.key, this.loading = false, required this.child});
  final bool loading;
  final Widget child;

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  late final _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  bool _started = false;

  void _play() {
    _controller.duration = motionDuration(context, _quick);
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    }
  }

  @override
  void didUpdateWidget(FadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading && !widget.loading) _play();
  }

  @override
  void dispose() {
    _opacity.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    alwaysIncludeSemantics: true,
    child: widget.child,
  );
}

/// Grows or shrinks smoothly when a message appears or goes away.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: motionDuration(context, _quick),
    curve: Curves.easeOut,
    alignment: Alignment.topCenter,
    child: child,
  );
}

/// Moves a progress bar to its new value instead of jumping.
class SmoothProgress extends StatelessWidget {
  const SmoothProgress({super.key, required this.value, required this.builder});
  final double value;
  final Widget Function(double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value),
    duration: motionDuration(context, _quick * 2),
    curve: Curves.easeOut,
    builder: (_, value, _) => builder(value),
  );
}

/// One gentle pop for a success moment.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .8, end: 1),
    duration: motionDuration(context, _quick * 2),
    curve: Curves.easeOutBack,
    child: child,
    builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
  );
}

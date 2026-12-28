import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/motion.dart';
import '../theme/cozy_colors.dart';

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
    if (shouldReduceMotion(context)) {
      _started = true;
      _controller.value = 1;
    } else if (!_started) {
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

/// Slides the next step in from the side. The child is never rebuilt from
/// scratch, so scroll position and choices are kept.
class StepSlide extends StatefulWidget {
  const StepSlide({super.key, required this.step, required this.child});
  final Object step;
  final Widget child;

  @override
  State<StepSlide> createState() => _StepSlideState();
}

class _StepSlideState extends State<StepSlide>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, value: 1);

  @override
  void didUpdateWidget(StepSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step == widget.step) return;
    _controller.duration = motionDuration(context, _quick * 2);
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (_, child) {
      final t = Curves.easeOut.transform(_controller.value);
      return Opacity(
        opacity: t,
        alwaysIncludeSemantics: true,
        child: Transform.translate(
          offset: Offset(40 * (1 - t), 0),
          child: child,
        ),
      );
    },
  );
}

/// One short shake when an error appears.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.error, required this.child});
  final String? error;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);

  @override
  void didUpdateWidget(Shake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.error == null || widget.error == oldWidget.error) return;
    _controller.duration = motionDuration(context, _quick * 2);
    if (_controller.duration != Duration.zero) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (_, child) => Transform.translate(
      // Three swings that fade out, ending exactly at rest.
      offset: Offset(
        math.sin(_controller.value * math.pi * 6) * 8 * (1 - _controller.value),
        0,
      ),
      child: child,
    ),
  );
}

/// Reveals a chart from left to right once.
class DrawIn extends StatelessWidget {
  const DrawIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => shouldReduceMotion(context)
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: motionDuration(context, _quick * 2),
          curve: Curves.easeOut,
          child: child,
          builder: (_, shown, child) =>
              ClipRect(clipper: _LeftPart(shown), child: child),
        );
}

class _LeftPart extends CustomClipper<Rect> {
  const _LeftPart(this.shown);
  final double shown;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, -8, size.width * shown + 8 * shown, size.height + 16);

  @override
  bool shouldReclip(_LeftPart old) => old.shown != shown;
}

/// A newly earned trophy rises once with a single gold burst.
class TrophyRise extends StatelessWidget {
  const TrophyRise({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: motionDuration(context, _quick * 4),
    child: child,
    builder: (_, value, child) {
      final rise = Curves.easeOutBack.transform(value);
      return Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (value > 0 && value < 1)
            Transform.scale(
              scale: .6 + value * 1.4,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(
                    0xFFE5A800,
                  ).withValues(alpha: (1 - value) * .35),
                ),
              ),
            ),
          Transform.translate(offset: Offset(0, (1 - rise) * 14), child: child),
        ],
      );
    },
  );
}

/// A new row, such as a chat message, rises in once. [animate] is read only
/// when the row first appears.
class ArriveIn extends StatelessWidget {
  const ArriveIn({
    super.key,
    required this.animate,
    required this.child,
    this.index = 0,
  }) : assert(index >= 0);
  final bool animate;
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final enabled =
        animate && index < w.staggerLimit && !shouldReduceMotion(context);
    final delay = enabled ? w.stagger * index : Duration.zero;
    final total = delay + _quick;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: enabled ? 0 : 1, end: 1),
      duration: enabled ? total : Duration.zero,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: Curves.easeOut,
      ),
      builder: (context, value, child) => Opacity(
        opacity: enabled ? value : 1,
        child: Transform.translate(
          offset: Offset(0, enabled ? (1 - value) * w.small : 0),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// The dot that breathes while the microphone is on. Still with reduced motion.
class RecordingPulse extends StatefulWidget {
  const RecordingPulse({super.key});
  @override
  State<RecordingPulse> createState() => _RecordingPulseState();
}

class _RecordingPulseState extends State<RecordingPulse>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (shouldReduceMotion(context)) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true, min: .3);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _pulse,
    child: Icon(
      Icons.circle,
      size: 12,
      color: Theme.of(context).colorScheme.error,
    ),
  );
}

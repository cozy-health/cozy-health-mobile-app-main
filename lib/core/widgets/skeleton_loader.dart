import 'package:flutter/material.dart';
import '../utils/motion.dart';

class SkeletonLoader extends StatefulWidget {
  const SkeletonLoader({
    super.key,
    this.height = 72,
    this.width,
    this.radius = 16,
  });
  final double height;
  final double? width;
  final double radius;
  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  void _syncMotion() {
    if (shouldReduceMotion(context) ||
        !_foreground ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
      _controller.value = 0;
    } else {
      _controller.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = colors.onSurface.withValues(alpha: .07);
    final light = colors.onSurface.withValues(alpha: .025);
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, _) {
            // The light band crosses from left to right, then starts again.
            final x = _controller.value * 4 - 2;
            return Container(
              height: widget.height,
              width: widget.width,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                gradient: LinearGradient(
                  begin: Alignment(x - 1, 0),
                  end: Alignment(x + 1, 0),
                  colors: [base, light, base],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Loading shape for lists: one card per row, as the rows will look.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.count = 5});
  final int count;
  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(20),
    itemCount: count,
    itemBuilder: (context, _) => Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FractionallySizedBox(
            widthFactor: .55,
            child: SkeletonLoader(height: 16, radius: 8),
          ),
          SizedBox(height: 10),
          SkeletonLoader(height: 12, radius: 6),
          SizedBox(height: 10),
          FractionallySizedBox(
            widthFactor: .8,
            child: SkeletonLoader(height: 12, radius: 6),
          ),
        ],
      ),
    ),
    separatorBuilder: (_, _) => const SizedBox(height: 16),
  );
}

/// Loading shape for a full page: heading, a large card, two halves, sections.
class ScreenSkeleton extends StatelessWidget {
  const ScreenSkeleton({super.key});

  static Widget _bar(double width, double height) => Align(
    alignment: Alignment.centerLeft,
    child: SkeletonLoader(width: width, height: height, radius: height / 2),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      primary: false,
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _bar(130, 14),
                  const SizedBox(height: 14),
                  _bar(110, 24),
                ],
              ),
            ),
            const SkeletonLoader(width: 40, height: 40, radius: 20),
          ],
        ),
        const SizedBox(height: 24),
        const SkeletonLoader(height: 140),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(child: SkeletonLoader(height: 96)),
            SizedBox(width: 12),
            Expanded(child: SkeletonLoader(height: 96)),
          ],
        ),
        const SizedBox(height: 32),
        _bar(100, 14),
        const SizedBox(height: 14),
        const SkeletonLoader(height: 120),
        const SizedBox(height: 32),
        _bar(130, 14),
        const SizedBox(height: 14),
        const SkeletonLoader(height: 72),
      ],
    ),
  );
}

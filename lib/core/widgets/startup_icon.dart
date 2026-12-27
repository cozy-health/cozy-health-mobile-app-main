import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../utils/motion.dart';

/// The Cozy mark shown while the app opens: the four logo pieces fly into
/// place, then the name and tagline appear.
class StartupIcon extends StatefulWidget {
  const StartupIcon({super.key});

  @override
  State<StartupIcon> createState() => _StartupIconState();
}

class _StartupIconState extends State<StartupIcon>
    with SingleTickerProviderStateMixin {
  /// Kept across instances so the loading screens that hand over to each other
  /// continue one animation instead of starting it again.
  static double _progress = 0;

  late final AnimationController _motion = AnimationController(
    vsync: this,
    value: _progress,
    duration: const Duration(seconds: 2),
  )..addListener(() => _progress = _motion.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (shouldReduceMotion(context)) {
      _motion.value = 1;
    } else if (!_motion.isCompleted) {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  double _span(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(
        ((_motion.value - begin) / (end - begin)).clamp(0.0, 1.0),
      );

  /// One logo piece arriving from [from] (logo units) with a turn.
  Widget _piece(
    String colour,
    double begin, {
    required Offset centre,
    Offset from = Offset.zero,
    double turn = 0,
    double scale = 1,
  }) {
    const width = 100.0, unit = width / 132;
    final t = _span(begin, begin + .2);
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: from * ((1 - t) * unit),
        child: Transform.rotate(
          angle: turn * (1 - t) * math.pi / 180,
          origin: (centre - const Offset(66, 62)) * unit,
          child: Transform.scale(
            scale: scale + (1 - scale) * t,
            origin: (centre - const Offset(66, 62)) * unit,
            child: SvgPicture.asset(
              'assets/svg/logo_$colour.svg',
              width: width,
              height: 124 * unit,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const dots = [
      Color(0xFF035FD6),
      Color(0xFFEF5B07),
      Color(0xFFEEC805),
      Color(0xFF02B94B),
    ];
    return Semantics(
      label: 'Cozy Health',
      image: true,
      excludeSemantics: true,
      // Shrinks as a whole on a short (sideways) screen or with large text.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final halo = _span(.38, .66);
            final word = _span(.34, .48);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 148,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: halo == 0 ? 0 : .5 * (1 - halo),
                          child: Transform.scale(
                            scale: .7 + halo,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: .18),
                                borderRadius: BorderRadius.circular(44),
                              ),
                            ),
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(44),
                          boxShadow: [
                            BoxShadow(
                              color: colors.primary.withValues(alpha: .14),
                              blurRadius: 36,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: const SizedBox.expand(),
                      ),
                      _piece(
                        'blue',
                        0,
                        centre: const Offset(54, 64),
                        scale: .6,
                      ),
                      _piece(
                        'orange',
                        .06,
                        centre: const Offset(21, 82),
                        from: const Offset(-40, 26),
                        turn: -25,
                      ),
                      _piece(
                        'yellow',
                        .12,
                        centre: const Offset(65, 15),
                        from: const Offset(-4, -40),
                        turn: 20,
                      ),
                      _piece(
                        'green',
                        .18,
                        centre: const Offset(102, 29),
                        from: const Offset(40, -22),
                        turn: 25,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Opacity(
                  opacity: word,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - word)),
                    child: Text(
                      'Cozy Health',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        // Lighter in dark mode so the name stays readable.
                        color: theme.brightness == Brightness.dark
                            ? const Color(0xFF6FA8FF)
                            : colors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (index, colour) in dots.indexed) ...[
                      if (index > 0) const SizedBox(width: 9),
                      Transform.scale(
                        scale: _span(
                          .48 + index * .04,
                          .58 + index * .04,
                          Curves.easeOutBack,
                        ),
                        child: SizedBox.square(
                          dimension: 7,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colour,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                Opacity(
                  opacity: _span(.56, .68),
                  child: Text(
                    'Your cozy space to check in.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 15,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

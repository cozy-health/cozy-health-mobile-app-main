import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../utils/motion.dart';

const _glow = Color(0xFFFF9A1F);
const _ice = Color(0xFF3FA9E0);

/// The streak flame. It flares when it appears, then keeps a soft glow.
/// The animation ends, so it never keeps the screen awake.
class StreakFire extends StatelessWidget {
  const StreakFire({super.key, required this.size, this.lit = true});

  final double size;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final flame = SvgPicture.asset(
      'assets/svg/streak_flame.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    if (!lit) return Opacity(opacity: .35, child: flame);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: shouldReduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 1600),
      child: flame,
      builder: (context, t, child) {
        // Two pulses that fade into a steady halo.
        final pulse = math.sin(t * math.pi * 4).abs() * (1 - t);
        return CustomPaint(
          painter: _HaloPainter(strength: math.min(1, t * 3), pulse: pulse),
          child: Transform.scale(
            scale: 1 + pulse * .14,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
    );
  }
}

class _HaloPainter extends CustomPainter {
  _HaloPainter({required this.strength, required this.pulse});
  final double strength, pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * .6);
    final radius = size.shortestSide * (.72 + pulse * .25);
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _glow.withValues(alpha: (.38 + pulse * .4) * strength),
            _glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter old) =>
      old.strength != strength || old.pulse != pulse;
}

/// The flame frozen in ice: a saved or used rest day.
class FrozenFire extends StatelessWidget {
  const FrozenFire({super.key, required this.size, this.filled = true});

  final double size;

  /// An empty rest day slot is drawn in grey.
  final bool filled;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _IcePainter(
      broken: 0,
      filled: filled,
      dark: Theme.of(context).brightness == Brightness.dark,
    ),
  );
}

/// A rest day being used: the ice shakes, cracks and falls away, and the
/// flame underneath glows.
class IceBreakFire extends StatelessWidget {
  const IceBreakFire({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    if (shouldReduceMotion(context)) return StreakFire(size: size);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2200),
      builder: (context, t, _) {
        if (t >= .72) return StreakFire(size: size);
        final shake = t > .15 && t < .4 ? math.sin(t * 160) * size * .018 : 0.0;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: CustomPaint(
            size: Size.square(size),
            painter: _IcePainter(
              broken: t,
              filled: true,
              dark: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
        );
      },
    );
  }
}

/// Drawn on a 144 x 144 grid, matching the design board.
class _IcePainter extends CustomPainter {
  _IcePainter({required this.broken, required this.filled, required this.dark});

  /// 0 is whole; cracks show from .25 and the pieces fly apart from .42.
  final double broken;
  final bool filled, dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 144);
    final (ice, edge, side, snow, snowEdge) = filled
        ? (0xFFC9ECFD, 0xFF3FA9E0, 0xFF8FD0F3, 0xFFFFFFFF, 0xFF8FD0F3)
        : dark
        ? (0xFF2B2B2B, 0xFF5C5C5C, 0xFF3A3A3A, 0xFF6E6E6E, 0xFF5C5C5C)
        : (0xFFE6E4DE, 0xFFB5B2AA, 0xFFD4D1C9, 0xFFFBFAF7, 0xFFB5B2AA);
    final apart = ((broken - .42) / .3).clamp(0.0, 1.0);

    if (apart == 0) {
      _block(canvas, Color(ice), Color(edge), Color(side));
      _flame(canvas);
      _shine(canvas);
      _snow(canvas, Color(snow), Color(snowEdge));
    } else {
      // The flame grows out to the size it glows at.
      _flame(canvas, grow: apart);
      // Six pieces of the block, each thrown away from the middle.
      for (var i = 0; i < 6; i++) {
        final angle = -math.pi / 2 + i * math.pi / 3 + .3;
        canvas.save();
        final away = apart * 46;
        canvas.translate(
          math.cos(angle) * away,
          math.sin(angle) * away + apart * apart * 22,
        );
        canvas.clipPath(
          Path()
            ..moveTo(72, 80)
            ..lineTo(
              72 + 130 * math.cos(angle - .53),
              80 + 130 * math.sin(angle - .53),
            )
            ..lineTo(
              72 + 130 * math.cos(angle + .53),
              80 + 130 * math.sin(angle + .53),
            )
            ..close(),
        );
        final fade = 1 - apart;
        _block(
          canvas,
          Color(ice).withValues(alpha: fade * .85),
          Color(edge).withValues(alpha: fade),
          Color(side).withValues(alpha: fade),
        );
        _snow(
          canvas,
          Color(snow).withValues(alpha: fade),
          Color(snowEdge).withValues(alpha: fade),
        );
        canvas.restore();
      }
    }

    final crack = ((broken - .25) / .17).clamp(0.0, 1.0);
    if (crack > 0 && apart == 0) {
      final lines = Path()
        ..moveTo(72, 80)
        ..lineTo(58, 62)
        ..lineTo(62, 52)
        ..lineTo(46, 34)
        ..moveTo(72, 80)
        ..lineTo(92, 70)
        ..lineTo(96, 58)
        ..lineTo(116, 46)
        ..moveTo(72, 80)
        ..lineTo(66, 104)
        ..lineTo(76, 112)
        ..lineTo(70, 134)
        ..moveTo(72, 80)
        ..lineTo(98, 100)
        ..lineTo(120, 104);
      for (final metric in lines.computeMetrics()) {
        final shown = metric.extractPath(0, metric.length * crack);
        canvas.drawPath(shown, _stroke(const Color(0xFF2B86BC), 3.5));
        canvas.drawPath(shown, _stroke(Colors.white, 1.5));
      }
    }

    // Snowflakes are only legible on the larger blocks.
    if (filled && apart == 0 && size.width >= 40) {
      for (final (x, y, r) in const [
        (13.0, 62.0, 10.0),
        (134.0, 60.0, 8.0),
        (127.0, 12.0, 11.0),
        (17.0, 12.0, 7.0),
        (9.0, 100.0, 6.0),
      ]) {
        _flake(canvas, Offset(x, y), r);
      }
    }
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _block(Canvas canvas, Color fill, Color edge, Color side) {
    final block = Path()
      ..moveTo(30, 40)
      ..quadraticBezierTo(30, 30, 41, 29)
      ..lineTo(104, 27)
      ..quadraticBezierTo(117, 27, 118, 40)
      ..lineTo(121, 118)
      ..quadraticBezierTo(121, 132, 107, 133)
      ..lineTo(39, 135)
      ..quadraticBezierTo(25, 135, 24, 121)
      ..close();
    canvas.drawPath(block, Paint()..color = fill);
    canvas.drawPath(block, _stroke(edge, 5));
    canvas.drawPath(
      Path()
        ..moveTo(104, 34)
        ..lineTo(112, 40)
        ..lineTo(115, 120)
        ..lineTo(103, 129)
        ..close(),
      Paint()..color = side,
    );
  }

  void _flame(Canvas canvas, {double grow = 0}) {
    final colors = filled
        ? const [Color(0xFFEF5B07), Color(0xFFFF9A1F), Color(0xFFEEC805)]
        : dark
        ? const [Color(0xFF555555), Color(0xFF636363), Color(0xFF737373)]
        : const [Color(0xFFC4C1B9), Color(0xFFD2CFC8), Color(0xFFE0DED8)];
    canvas.save();
    canvas.translate(36 - 24 * grow, 40 - 40 * grow);
    canvas.scale(.6 + .4 * grow);
    final outer = Path()
      ..moveTo(64, 4)
      ..cubicTo(68, 30, 90, 42, 102, 64)
      ..cubicTo(108, 74, 110, 84, 110, 92)
      ..cubicTo(110, 121, 88, 140, 60, 140)
      ..cubicTo(32, 140, 10, 121, 10, 92)
      ..cubicTo(10, 74, 18, 60, 31, 49)
      ..cubicTo(32, 62, 38, 70, 46, 72)
      ..cubicTo(38, 45, 47, 20, 64, 4)
      ..close();
    final middle = Path()
      ..moveTo(62, 52)
      ..cubicTo(66, 70, 92, 80, 92, 105)
      ..cubicTo(92, 125, 78, 138, 60, 138)
      ..cubicTo(42, 138, 28, 125, 28, 106)
      ..cubicTo(28, 93, 35, 84, 43, 78)
      ..cubicTo(44, 86, 48, 91, 54, 93)
      ..cubicTo(50, 76, 53, 62, 62, 52)
      ..close();
    final core = Path()
      ..moveTo(60, 86)
      ..cubicTo(66, 100, 78, 106, 78, 119)
      ..cubicTo(78, 130, 70, 137, 60, 137)
      ..cubicTo(50, 137, 42, 130, 42, 119)
      ..cubicTo(42, 108, 54, 101, 60, 86)
      ..close();
    for (final (path, color) in [
      (outer, colors[0]),
      (middle, colors[1]),
      (core, colors[2]),
    ]) {
      canvas.drawPath(path, Paint()..color = color);
    }
    canvas.restore();
  }

  void _shine(Canvas canvas) {
    if (!filled) return;
    canvas.drawRect(
      const Rect.fromLTRB(30, 34, 103, 128),
      Paint()..color = const Color(0x2EBFE9FF),
    );
    final shine = Colors.white.withValues(alpha: .75);
    canvas.drawLine(
      const Offset(36, 82),
      const Offset(58, 50),
      _stroke(shine, 7),
    );
    canvas.drawLine(
      const Offset(36, 101),
      const Offset(42, 92),
      _stroke(shine, 6),
    );
  }

  void _snow(Canvas canvas, Color fill, Color edge) {
    final top = Path()
      ..moveTo(22, 38)
      ..cubicTo(20, 26, 32, 20, 43, 24)
      ..cubicTo(50, 12, 70, 10, 80, 19)
      ..cubicTo(92, 12, 110, 16, 112, 24)
      ..cubicTo(124, 24, 128, 38, 118, 42)
      ..cubicTo(114, 45, 109, 42, 106, 40)
      ..cubicTo(103, 40, 104, 54, 96, 54)
      ..cubicTo(89, 54, 92, 41, 85, 40)
      ..cubicTo(76, 40, 77, 46, 68, 46)
      ..cubicTo(60, 46, 62, 39, 54, 40)
      ..cubicTo(48, 41, 50, 62, 41, 62)
      ..cubicTo(33, 62, 37, 45, 30, 44)
      ..cubicTo(26, 44, 23, 42, 22, 38)
      ..close();
    final foot = Path()
      ..moveTo(14, 136)
      ..cubicTo(18, 124, 32, 125, 38, 130)
      ..cubicTo(46, 123, 58, 128, 60, 134)
      ..cubicTo(70, 130, 82, 130, 88, 134)
      ..cubicTo(94, 124, 108, 123, 114, 130)
      ..cubicTo(124, 126, 132, 130, 132, 136)
      ..quadraticBezierTo(132, 140, 126, 140)
      ..lineTo(20, 140)
      ..quadraticBezierTo(14, 140, 14, 136)
      ..close();
    for (final path in [top, foot]) {
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(path, _stroke(edge, 3.5));
    }
  }

  void _flake(Canvas canvas, Offset at, double r) {
    final paint = _stroke(_ice, 2.6);
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 - math.pi / 2;
      final arm = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(at, at + arm * r, paint);
      final mid = at + arm * (r * .55);
      for (final turn in const [-.8, .8]) {
        canvas.drawLine(
          mid,
          mid + Offset(math.cos(a + turn), math.sin(a + turn)) * (r * .35),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_IcePainter old) =>
      old.broken != broken || old.filled != filled || old.dark != dark;
}

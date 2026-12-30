import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'wellness_panel.dart';

/// Drawing for empty and failed states: an icon in a soft circle, or a sprout.
/// It grows in once and then stays still, so nothing loops on a quiet screen.
class StateArt extends StatelessWidget {
  const StateArt({super.key, this.icon})
    : sheet = false,
      done = false,
      asset = null;

  /// One of the app's own pictures, inside the round backdrop.
  const StateArt.asset(this.asset, {super.key})
    : icon = null,
      sheet = false,
      done = false;

  /// A page with lines on it, for reading and questions.
  const StateArt.sheet({super.key})
    : icon = null,
      sheet = true,
      done = false,
      asset = null;

  /// A solid tick, for something that is finished.
  const StateArt.done({super.key})
    : icon = null,
      sheet = false,
      done = true,
      asset = null;

  final IconData? icon;
  final String? asset;
  final bool sheet, done;

  @override
  Widget build(BuildContext context) {
    final color = wellnessAccentInk(context);
    final art = done
        ? CustomPaint(size: const Size(150, 150), painter: _Done(color))
        : sheet
        ? CustomPaint(
            size: const Size(150, 150),
            painter: _Sheet(color, Theme.of(context).colorScheme.surface),
          )
        : icon == null && asset == null
        ? CustomPaint(size: const Size(150, 150), painter: _Sprout(color))
        : Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: asset == null
                ? Icon(icon, size: 48, color: color)
                : SvgPicture.asset(asset!, width: 84, height: 84),
          );
    if (MediaQuery.disableAnimationsOf(context)) {
      return ExcludeSemantics(child: art);
    }
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .85, end: 1),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: art,
      ),
    );
  }
}

class _Sprout extends CustomPainter {
  const _Sprout(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 150);
    final soft = Paint()..color = color.withValues(alpha: .18);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawOval(const Rect.fromLTWH(30, 126, 90, 12), soft);
    canvas.drawCircle(const Offset(20, 42), 5, soft);
    canvas.drawCircle(const Offset(132, 30), 7, soft);
    canvas.drawCircle(const Offset(138, 92), 4, soft);
    final left = Path()
      ..moveTo(75, 82)
      ..cubicTo(45, 86, 30, 68, 30, 48)
      ..cubicTo(56, 44, 74, 58, 75, 82)
      ..close();
    final right = Path()
      ..moveTo(75, 70)
      ..cubicTo(76, 46, 92, 30, 122, 32)
      ..cubicTo(122, 56, 104, 74, 75, 70)
      ..close();
    canvas.drawPath(left, soft);
    canvas.drawPath(left, line);
    canvas.drawPath(right, line);
    canvas.drawLine(const Offset(75, 70), const Offset(75, 130), line);
    canvas.drawLine(const Offset(52, 130), const Offset(98, 130), line);
  }

  @override
  bool shouldRepaint(_Sprout old) => old.color != color;
}

class _Sheet extends CustomPainter {
  const _Sheet(this.color, this.paper);

  final Color color;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 150);
    final soft = Paint()..color = color.withValues(alpha: .18);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(const Rect.fromLTWH(32, 130, 86, 12), soft);
    canvas.drawCircle(const Offset(20, 24), 5, soft);
    canvas.drawCircle(const Offset(133, 10), 7, soft);
    canvas.drawCircle(const Offset(143, 82), 4, soft);
    final page = RRect.fromRectAndRadius(
      const Rect.fromLTWH(42, 22, 66, 100),
      const Radius.circular(12),
    );
    canvas.drawRRect(page, Paint()..color = paper);
    canvas.drawRRect(page, line);
    canvas.drawLine(const Offset(58, 50), const Offset(93, 50), line);
    canvas.drawLine(const Offset(58, 70), const Offset(93, 70), line);
    canvas.drawLine(const Offset(58, 90), const Offset(78, 90), line);
  }

  @override
  bool shouldRepaint(_Sheet old) => old.color != color || old.paper != paper;
}

class _Done extends CustomPainter {
  const _Done(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 150);
    final soft = Paint()..color = color.withValues(alpha: .18);
    canvas.drawOval(const Rect.fromLTWH(21, 134, 108, 14), soft);
    canvas.drawCircle(const Offset(9, 27), 5, soft);
    canvas.drawCircle(const Offset(133, 9), 7, soft);
    canvas.drawCircle(const Offset(143, 87), 4, soft);
    canvas.drawCircle(const Offset(75, 70), 46, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(55, 71)
        ..lineTo(69, 85)
        ..lineTo(96, 56),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Done old) => old.color != color;
}

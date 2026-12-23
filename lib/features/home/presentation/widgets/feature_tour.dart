import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/app_button.dart';

class FeatureTourTargets {
  final hero = GlobalKey();
  final journal = GlobalKey();
  final provider = GlobalKey();
  final crisis = GlobalKey();
}

/// Shows the tour once, by itself, when the loaded Home is first on screen:
/// after a fresh install and for every new account, guests included.
class FeatureTour extends StatefulWidget {
  const FeatureTour({super.key, required this.child, this.targets});
  final Widget child;
  final FeatureTourTargets? targets;

  static const _deviceKey = 'feature_tour_seen_on_device';

  @override
  State<FeatureTour> createState() => _FeatureTourState();
}

class _FeatureTourState extends State<FeatureTour> {
  OverlayEntry? _entry;
  String? _owner;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    if (widget.targets != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
    }
  }

  Future<bool> _isDue() async {
    final settings = await LocalDbService().settingsBox();
    final seen = settings.get('has_seen_tour');
    if (seen == true) return false;
    if (settings.get('new_account_tour_pending') == true || seen == false) {
      return true;
    }
    final device = await SharedPreferences.getInstance();
    return device.getBool(FeatureTour._deviceKey) != true;
  }

  Future<void> _maybeStart() async {
    try {
      final local = LocalDbService();
      final owner = local.activeUserId;
      if (!await _isDue()) return;
      if (!mounted || owner != local.activeUserId) return;
      final hero = widget.targets!.hero.currentContext;
      if (!mounted || hero == null || !hero.mounted) return;
      await Scrollable.ensureVisible(hero, alignment: .05);
      if (!mounted || !hero.mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Never cover another tab, dialog or pushed page.
        if (!mounted ||
            _entry != null ||
            owner != local.activeUserId ||
            !TickerMode.valuesOf(context).enabled ||
            ModalRoute.of(context)?.isCurrent == false) {
          return;
        }
        _owner = owner;
        _show();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    } catch (_) {
      // The tour should never prevent access to Home.
    }
  }

  void _show() {
    final targets = widget.targets!;
    final steps = [
      _Step(
        targets.hero,
        "Log how you're feeling",
        'Your check-in starts here.',
      ),
      _Step(
        targets.journal,
        'Keep a private journal',
        'Tap Journal to make room for your thoughts.',
      ),
      if (targets.provider.currentContext != null)
        _Step(
          targets.provider,
          'Talk to your provider',
          'Message your provider and share selected history in the Provider tab.',
        ),
      _Step(
        targets.crisis,
        'Get help when you need it',
        'The heart button helps you contact your next of kin.',
      ),
      const _Step(null, "You're all set", 'Explore at your own pace.'),
    ];
    final entry = OverlayEntry(
      builder: (_) => _TourOverlay(steps: steps, onDone: _complete),
    );
    _entry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  void _remove() {
    final entry = _entry;
    _entry = null;
    if (entry == null) return;
    entry.remove();
    entry.dispose();
  }

  Future<void> _complete() async {
    if (_closing) return;
    _closing = true;
    _remove();
    try {
      if (_owner != LocalDbService().activeUserId) return;
      final settings = await LocalDbService().settingsBox();
      if (_owner != LocalDbService().activeUserId) return;
      await settings.putAll({
        'has_seen_tour': true,
        'new_account_tour_pending': false,
      });
      final device = await SharedPreferences.getInstance();
      await device.setBool(FeatureTour._deviceKey, true);
    } catch (_) {
      // It may be offered again next time; Home stays usable.
    }
  }

  @override
  void dispose() {
    _remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Step {
  const _Step(this.target, this.title, this.message);
  final GlobalKey? target;
  final String title, message;
}

class _TourOverlay extends StatefulWidget {
  const _TourOverlay({required this.steps, required this.onDone});
  final List<_Step> steps;
  final VoidCallback onDone;

  @override
  State<_TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<_TourOverlay> {
  int _index = 0;

  Rect _targetRect(Size screen) {
    final box = widget.steps[_index].target?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return screen.center(Offset.zero) & Size.zero;
    }
    // The overlay covers the whole screen, so global positions are its own.
    final origin = box.localToGlobal(Offset.zero);
    return (origin & box.size).inflate(6).intersect(Offset.zero & screen);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reduce = media.disableAnimations || media.accessibleNavigation;
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 380);
    final screen = media.size;
    final theme = Theme.of(context);
    final step = widget.steps[_index];
    final last = _index == widget.steps.length - 1;
    final rect = _targetRect(screen);
    final pointed = rect.width > 0 && step.target != null;

    // The card sits beside what it describes: under it, or over it.
    const gap = 14.0, side = 16.0;
    final top = media.padding.top + 12;
    final bottom = screen.height - media.padding.bottom - 12;
    final roomBelow = bottom - rect.bottom - gap;
    final roomAbove = rect.top - gap - top;
    final below = pointed && roomBelow >= roomAbove;
    final fits = pointed && math.max(roomBelow, roomAbove) >= 250;
    final cardWidth = math.min(screen.width - side * 2, 400.0);
    final double left = pointed
        ? (rect.center.dx - cardWidth / 2).clamp(
            side,
            math.max(side, screen.width - side - cardWidth),
          )
        : (screen.width - cardWidth) / 2;
    final arrowX = (rect.center.dx - left - 9).clamp(20.0, cardWidth - 38);

    final card = Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(22),
      elevation: 8,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var i = 0; i < widget.steps.length; i++)
                  AnimatedContainer(
                    duration: duration,
                    width: i == _index ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(
                        alpha: i == _index ? 1 : .3,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                const Spacer(),
                Text(
                  'Tour ${_index + 1} of ${widget.steps.length}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(step.title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 6),
            Text(step.message, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 18),
            AppButton(
              text: last ? 'Done' : 'Next',
              onPressed: last ? widget.onDone : () => setState(() => _index++),
            ),
            if (!last)
              AppButton(
                text: 'Skip tour',
                role: AppButtonRole.tertiary,
                onPressed: widget.onDone,
              ),
          ],
        ),
      ),
    );

    Widget arrow(bool up) => Padding(
      padding: EdgeInsets.only(left: arrowX),
      child: CustomPaint(
        size: const Size(18, 9),
        painter: _Arrow(theme.colorScheme.surfaceContainerHigh, up: up),
      ),
    );

    final body = AnimatedSwitcher(
      duration: duration,
      child: KeyedSubtree(
        key: ValueKey(_index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fits && below) arrow(true),
            Flexible(child: card),
            if (fits && !below) arrow(false),
          ],
        ),
      ),
    );

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: 'Feature tour',
      child: BlockSemantics(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: TweenAnimationBuilder<Rect?>(
                  tween: RectTween(begin: rect, end: rect),
                  duration: duration,
                  curve: Curves.easeInOutCubic,
                  builder: (context, value, _) => CustomPaint(
                    painter: _Spotlight(
                      value ?? rect,
                      scrim: theme.colorScheme.scrim.withValues(alpha: .72),
                      ring: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ),
            if (fits)
              Positioned(
                left: left,
                width: cardWidth,
                top: below ? rect.bottom + gap - 4 : top,
                bottom: below
                    ? screen.height - bottom
                    : screen.height - rect.top + gap - 4,
                child: Align(
                  alignment: below
                      ? Alignment.topCenter
                      : Alignment.bottomCenter,
                  child: body,
                ),
              )
            else
              Positioned(
                left: (screen.width - cardWidth) / 2,
                width: cardWidth,
                top: top,
                bottom: screen.height - bottom,
                child: Align(
                  alignment: pointed
                      ? Alignment.bottomCenter
                      : Alignment.center,
                  child: body,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Spotlight extends CustomPainter {
  const _Spotlight(this.hole, {required this.scrim, required this.ring});
  final Rect hole;
  final Color scrim, ring;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(hole, const Radius.circular(18));
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (hole.width > 1) shade.addRRect(rrect);
    canvas.drawPath(shade, Paint()..color = scrim);
    if (hole.width > 1) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ring,
      );
    }
  }

  @override
  bool shouldRepaint(_Spotlight old) =>
      old.hole != hole || old.scrim != scrim || old.ring != ring;
}

class _Arrow extends CustomPainter {
  const _Arrow(this.color, {required this.up});
  final Color color;
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, up ? size.height : 0)
      ..lineTo(size.width / 2, up ? 0 : size.height)
      ..lineTo(size.width, up ? size.height : 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Arrow old) => old.color != color || old.up != up;
}

import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/utils/motion.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';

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
      await Scrollable.ensureVisible(
        hero,
        alignmentPolicy:
            (hero.size?.height ?? 0) > MediaQuery.sizeOf(hero).height * .6
            ? ScrollPositionAlignmentPolicy.explicit
            : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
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

/// Points at the one thing to do on a screen, the first time it is seen.
/// It waits until the Home tour is over, so the two never stack.
class ScreenGuide extends StatefulWidget {
  const ScreenGuide({
    super.key,
    required this.id,
    required this.title,
    required this.message,
    required this.onShow,
    required this.child,
  });

  final String id, title, message;

  /// What "Show me" does: the same as tapping [child].
  final VoidCallback onShow;
  final Widget child;

  @override
  State<ScreenGuide> createState() => _ScreenGuideState();
}

class _ScreenGuideState extends State<ScreenGuide> {
  final _target = GlobalKey();
  OverlayEntry? _entry;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hidden tabs are built too; wait until this one is on screen.
    if (_asked || !TickerMode.valuesOf(context).enabled) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  Future<void> _maybeShow() async {
    try {
      final local = LocalDbService();
      final owner = local.activeUserId;
      final settings = await local.settingsBox();
      final key = 'guide_${widget.id}';
      if (settings.get('has_seen_tour') != true || settings.get(key) == true) {
        return;
      }
      if (!mounted ||
          owner != local.activeUserId ||
          !TickerMode.valuesOf(context).enabled ||
          ModalRoute.of(context)?.isCurrent == false) {
        _asked = false;
        return;
      }
      await settings.put(key, true);
      if (!mounted) return;
      final entry = OverlayEntry(
        builder: (_) => _TourOverlay(
          steps: [_Step(_target, widget.title, widget.message)],
          onDone: _remove,
          onShow: () {
            _remove();
            widget.onShow();
          },
        ),
      );
      _entry = entry;
      Overlay.of(context, rootOverlay: true).insert(entry);
    } catch (_) {
      // A hint must never get in the way of the screen.
    }
  }

  void _remove() {
    final entry = _entry;
    _entry = null;
    entry?.remove();
    entry?.dispose();
  }

  @override
  void dispose() {
    _remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _target, child: widget.child);
}

class _TourOverlay extends StatefulWidget {
  const _TourOverlay({required this.steps, required this.onDone, this.onShow});
  final List<_Step> steps;
  final VoidCallback onDone;
  final VoidCallback? onShow;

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
    final reduce = shouldReduceMotion(context);
    final w = context.cozyColors.wellness;
    final duration = reduce ? Duration.zero : w.transition;
    final screen = media.size;
    final theme = Theme.of(context);
    final step = widget.steps[_index];
    final last = _index == widget.steps.length - 1;
    final target = _targetRect(screen);
    // SafeArea and the floating bar settle after a resize or the Home transition.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _targetRect(screen) != target) setState(() {});
    });
    final pointed = !target.isEmpty && step.target != null;
    final side = w.tourInset;
    final gap = w.small;
    // On a bent or hinged screen the card stays on the target's side.
    var area = Offset.zero & screen;
    final fold = CozyDuoLayout.separatingFold(context);
    if (fold != null) {
      if (fold.height >= fold.width) {
        area = target.center.dx < fold.center.dx
            ? Rect.fromLTRB(0, 0, fold.left, screen.height)
            : Rect.fromLTRB(fold.right, 0, screen.width, screen.height);
      } else {
        area = target.center.dy < fold.center.dy
            ? Rect.fromLTRB(0, 0, screen.width, fold.top)
            : Rect.fromLTRB(0, fold.bottom, screen.width, screen.height);
      }
    }
    final top = math.max(media.padding.top, area.top) + gap;
    final bottom =
        math.min(screen.height - media.padding.bottom, area.bottom) - gap;
    final below = pointed && bottom - target.bottom >= target.top - top;
    // A large-text check-in can be taller than the viewport. Leave an
    // accessible scrollable card and point into the visible part of the hero.
    final reserve = target.height > screen.height * .6
        ? math.min(328.0, (bottom - top) * .56)
        : math.min(180.0, (bottom - top) * .42);
    final rect = !pointed
        ? target
        : below
        ? target.intersect(Rect.fromLTRB(0, 0, screen.width, bottom - reserve))
        : target.intersect(
            Rect.fromLTRB(0, top + reserve, screen.width, screen.height),
          );
    final cardWidth = math.min(area.width - side * 2, w.tourWidth);
    final double left = pointed
        ? (rect.center.dx - cardWidth / 2).clamp(
            area.left + side,
            math.max(area.left + side, area.right - side - cardWidth),
          )
        : area.left + (area.width - cardWidth) / 2;
    final arrowX = (rect.center.dx - left - 9).clamp(20.0, cardWidth - 38);

    final available = below ? bottom - rect.bottom : rect.top - top;
    // A short, wide screen (a sideways Duo) has its room beside the target.
    final beside =
        pointed &&
        available < 296 &&
        area.right - target.right - gap - side >= cardWidth;
    final hole = beside ? target : rect;
    final compact = pointed && !beside && available < 296;
    final card = Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(w.moodRadius),
      elevation: 8,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: w.tourInset,
          vertical: compact ? w.small : w.tourInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.onShow != null
                  ? 'Quick guide'
                  : 'Tour ${_index + 1} of ${widget.steps.length}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: w.tabCaption,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                step.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 21,
                  height: 1.25,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w600,
                  color: w.primaryText(context),
                ),
              ),
            ),
            SizedBox(height: compact ? 6 : 12),
            Text(
              step.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: w.tabBody,
                letterSpacing: 0,
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: compact ? 12 : 22),
            AppButton(
              text: widget.onShow != null
                  ? 'Show me'
                  : last
                  ? 'Done'
                  : 'Next',
              onPressed:
                  widget.onShow ??
                  (last ? widget.onDone : () => setState(() => _index++)),
            ),
            if (!last || widget.onShow != null)
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: Size.fromHeight(w.touch),
                  foregroundColor: theme.brightness == Brightness.dark
                      ? w.tabInk(true)
                      : w.actionBlue,
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontSize: w.tabBody,
                    letterSpacing: 0,
                  ),
                ),
                onPressed: widget.onDone,
                child: Text(widget.onShow != null ? 'Skip' : 'Skip tour'),
              ),
          ],
        ),
      ),
    );

    Widget arrow(bool up) => Padding(
      padding: EdgeInsets.only(left: arrowX),
      child: CustomPaint(
        key: const ValueKey("tour-pointer"),
        size: const Size(18, 9),
        painter: _Arrow(
          theme.brightness == Brightness.dark
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.surface,
          up: up,
        ),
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
            if (pointed && !beside && below) arrow(true),
            Flexible(child: card),
            if (pointed && !beside && !below) arrow(false),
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
                  tween: RectTween(begin: hole, end: hole),
                  duration: duration,
                  curve: Curves.easeInOutCubic,
                  builder: (context, value, _) => CustomPaint(
                    painter: _Spotlight(
                      value ?? hole,
                      scrim: w.tourShade(theme.brightness == Brightness.dark),
                      ring: theme.colorScheme.surface,
                    ),
                  ),
                ),
              ),
            ),
            if (beside)
              Positioned(
                left: target.right + gap,
                width: cardWidth,
                top: top,
                bottom: screen.height - bottom,
                child: Align(alignment: Alignment.center, child: body),
              )
            else if (pointed)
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
                left: area.left + (area.width - cardWidth) / 2,
                width: cardWidth,
                top: top,
                bottom: screen.height - bottom,
                child: Align(alignment: Alignment.center, child: body),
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
    final round = (hole.width - hole.height).abs() < 2 && hole.width < 70;
    final rrect = RRect.fromRectAndRadius(
      hole,
      Radius.circular(round ? hole.width / 2 : 18),
    );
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
          ..strokeWidth = round ? 4 : 2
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

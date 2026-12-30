import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Window information remains outside the route tree so resizing preserves
/// the active screen and its controllers.
class CozyDuoWindow extends StatefulWidget {
  const CozyDuoWindow({
    super.key,
    required this.child,
    this.previewFoldable = false,
  });

  final Widget child;
  final bool previewFoldable;

  @override
  State<CozyDuoWindow> createState() => _CozyDuoWindowState();
}

class _CozyDuoWindowState extends State<CozyDuoWindow>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('cozy_health/window');
  bool _hasHinge = false;
  bool _inMultiWindow = false;
  bool _observedFold = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readWindow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observedFold |= MediaQuery.displayFeaturesOf(
      context,
    ).any(CozyDuoLayout.isFold);
  }

  @override
  void didChangeMetrics() => _readWindow();

  Future<void> _readWindow() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final revision = ++_revision;
    try {
      final info = await _channel.invokeMapMethod<String, bool>('deviceLayout');
      if (!mounted || revision != _revision || info == null) return;
      final hinge = info['hasHinge'] ?? false;
      final multiWindow = info['inMultiWindow'] ?? false;
      if (hinge == _hasHinge && multiWindow == _inMultiWindow) return;
      setState(() {
        _hasHinge = hinge;
        _inMultiWindow = multiWindow;
      });
    } on MissingPluginException {
      // The test harness and platforms without the channel use window features.
    } on PlatformException {
      // Window features still provide the active split geometry.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FoldableCapability(
    foldable: widget.previewFoldable || _observedFold || _hasHinge,
    inMultiWindow: _inMultiWindow,
    child: widget.child,
  );
}

class _FoldableCapability extends InheritedWidget {
  const _FoldableCapability({
    required this.foldable,
    required this.inMultiWindow,
    required super.child,
  });

  final bool foldable, inMultiWindow;

  @override
  bool updateShouldNotify(_FoldableCapability oldWidget) =>
      oldWidget.foldable != foldable ||
      oldWidget.inMultiWindow != inMultiWindow;
}

abstract final class CozyDuoLayout {
  static bool isFold(DisplayFeature feature) =>
      feature.type == DisplayFeatureType.fold ||
      feature.type == DisplayFeatureType.hinge;

  static Rect? separatingFold(BuildContext context) =>
      MediaQuery.displayFeaturesOf(context)
          .where(
            (feature) =>
                isFold(feature) &&
                (feature.type == DisplayFeatureType.hinge ||
                    feature.state == DisplayFeatureState.postureHalfOpened),
          )
          .firstOrNull
          ?.bounds;

  /// Whether the main tabs belong on the side: a closed or sideways iPhone Duo
  /// and Android foldables. Tablets and ordinary phones keep the bottom bar.
  static bool sideNavigation(BuildContext context) {
    final capability = context
        .dependOnInheritedWidgetOfExactType<_FoldableCapability>();
    if (capability?.inMultiWindow == true) return false;
    final size = MediaQuery.sizeOf(context);
    final foldable = capability?.foldable == true;
    // Apple reports no fold to Flutter, so the Duo is known by its shape: a
    // closed one is unusually wide for a phone.
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    if (!foldable && !ios) return false;
    final closed =
        size.width >= 450 &&
        size.width < 500 &&
        size.height > size.width &&
        size.height < size.width * 1.6;
    final sideways =
        size.width > size.height &&
        size.width >= 720 &&
        (foldable ||
            (size.width < 1100 && size.height >= 600 && size.height < 720));
    return closed || sideways;
  }

  static bool sideControls(BuildContext context, Size available) {
    // Never a second strip beside the side tab bar.
    if (CozySideRail.of(context)) return false;
    final capability = context
        .dependOnInheritedWidgetOfExactType<_FoldableCapability>();
    final inner =
        MediaQuery.displayFeaturesOf(context).any(isFold) ||
        available.shortestSide >= 600;
    if (capability?.foldable == true &&
        capability?.inMultiWindow != true &&
        !inner) {
      return available.width >= 320;
    }
    return available.width > available.height && available.width >= 720;
  }

  /// Pane coordinates are relative to the visible content, after app chrome.
  static (Rect, Rect)? panes(
    BuildContext context,
    Size content, {
    double top = 0,
    double listFraction = .4,
  }) {
    final fold = separatingFold(context);
    if (fold != null) {
      if (fold.height >= fold.width &&
          fold.left >= 220 &&
          content.width - fold.right >= 220) {
        return (
          Rect.fromLTRB(0, 0, fold.left, content.height),
          Rect.fromLTRB(fold.right, 0, content.width, content.height),
        );
      }
      final upperEnd = fold.top - top;
      final lowerStart = fold.bottom - top;
      if (fold.width > fold.height &&
          upperEnd >= 140 &&
          content.height - lowerStart >= 140) {
        return (
          Rect.fromLTRB(0, 0, content.width, upperEnd),
          Rect.fromLTRB(0, lowerStart, content.width, content.height),
        );
      }
      return null;
    }
    if (content.width < 720 ||
        MediaQuery.textScalerOf(context).scale(16) > 24) {
      return null;
    }
    final divider = (content.width * listFraction)
        .clamp(280.0, 400.0)
        .toDouble();
    return (
      Rect.fromLTRB(0, 0, divider, content.height),
      Rect.fromLTRB(divider + 1, 0, content.width, content.height),
    );
  }
}

/// Keeps single-pane destinations off a separating fold without replacing the
/// Navigator or its active state when a folding feature appears.
class CozySafePane extends StatelessWidget {
  const CozySafePane({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final outer = Offset.zero & media.size;
    final fold = enabled ? CozyDuoLayout.separatingFold(context) : null;
    final bounds = fold == null
        ? outer
        : DisplayFeatureSubScreen.subScreensInBounds(outer, [fold]).reduce(
            (first, second) =>
                first.width * first.height >= second.width * second.height
                ? first
                : second,
          );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        bounds.left,
        bounds.top,
        outer.right - bounds.right,
        outer.bottom - bounds.bottom,
      ),
      child: MediaQuery(
        data: bounds == outer
            ? media
            : media.removeDisplayFeatures(bounds).copyWith(size: bounds.size),
        child: child,
      ),
    );
  }
}

/// Left/top list and right/bottom detail. Both stay mounted during resizing.
class CozyDuoListDetail extends StatelessWidget {
  const CozyDuoListDetail({
    super.key,
    required this.list,
    required this.detail,
    required this.showDetail,
    this.top = 0,
    this.detailBackground,
    this.listFraction = .4,
  });

  final Widget list, detail;
  final bool showDetail;
  final double top;
  final Color? detailBackground;
  final double listFraction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final panes = CozyDuoLayout.panes(
        context,
        size,
        top: top,
        listFraction: listFraction,
      );
      final full = Offset.zero & size;
      return ColoredBox(
        color: Theme.of(context).dividerColor,
        child: Stack(
          children: [
            Positioned.fromRect(
              key: const ValueKey('duo-list'),
              rect: panes?.$1 ?? full,
              child: Offstage(
                offstage: panes == null && showDetail,
                child: TickerMode(
                  enabled: panes != null || !showDetail,
                  child: Material(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: list,
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              key: const ValueKey('duo-detail'),
              rect: panes?.$2 ?? full,
              child: Offstage(
                offstage: panes == null && !showDetail,
                child: TickerMode(
                  enabled: panes != null || showDetail,
                  child: Material(
                    color:
                        detailBackground ??
                        Theme.of(context).scaffoldBackgroundColor,
                    child: detail,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Places page actions beside the content in Duo poses. Compact phones retain
/// the standard AppBar. The body uses the same position in the widget tree.
class CozyDuoPage extends StatelessWidget {
  const CozyDuoPage({
    super.key,
    required this.toolbar,
    required this.body,
    this.backgroundColor,
  });

  final AppBar toolbar;
  final Widget body;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = CozyDuoLayout.sideControls(context, box.biggest);
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: side ? null : toolbar,
        body: Row(
          textDirection: TextDirection.ltr,
          children: [
            Expanded(
              key: const ValueKey('duo-page-body'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (side && toolbar.title != null)
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: DefaultTextStyle(
                          style: Theme.of(context).textTheme.titleLarge!,
                          child: toolbar.title!,
                        ),
                      ),
                    ),
                  Expanded(
                    key: const ValueKey('duo-page-content'),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: side && toolbar.title != null,
                      child: body,
                    ),
                  ),
                ],
              ),
            ),
            if (side)
              ColoredBox(
                color: Theme.of(context).colorScheme.surface,
                child: SafeArea(
                  child: SizedBox(
                    width: 56,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        if (toolbar.leading != null) toolbar.leading!,
                        ...?toolbar.actions,
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class CozyContentWidth extends StatelessWidget {
  const CozyContentWidth({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

class CozyAdaptiveColumns extends StatelessWidget {
  const CozyAdaptiveColumns({
    super.key,
    required this.leading,
    required this.trailing,
    required this.compactSpacing,
    required this.columnSpacing,
    this.leadingFlex = 1,
    this.horizontalInset = 0,
  });

  final Widget leading, trailing;
  final double compactSpacing, columnSpacing;
  final int leadingFlex;
  final double horizontalInset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fold = CozyDuoLayout.separatingFold(context);
      final book = fold != null && fold.height >= fold.width;
      final left = book ? fold.left - horizontalInset : 0.0;
      final right = book ? box.maxWidth - (fold.right - horizontalInset) : 0.0;
      final spansBook = book && left >= 220 && right >= 220;
      final wide =
          spansBook ||
          (fold == null &&
              box.maxWidth >= 620 &&
              MediaQuery.textScalerOf(context).scale(16) <= 22);
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        spacing: spansBook
            ? fold.width
            : (wide ? columnSpacing : compactSpacing),
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: spansBook ? left.round() : (wide ? leadingFlex : 0),
            child: leading,
          ),
          Expanded(
            flex: spansBook ? right.round() : (wide ? 1 : 0),
            child: trailing,
          ),
        ],
      );
    },
  );
}

/// Marks the screens shown beside the side tab bar, which holds their actions.
class CozySideRail extends InheritedWidget {
  const CozySideRail({super.key, required this.shown, required super.child});

  final bool shown;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CozySideRail>()?.shown ??
      false;

  @override
  bool updateShouldNotify(CozySideRail oldWidget) => oldWidget.shown != shown;
}

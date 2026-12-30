import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';
import '../theme/cozy_colors.dart';
import '../theme/glass_tokens.dart';
import '../utils/motion.dart';
import 'app_pressable.dart';
import '../theme/app_text_styles.dart';

class CustomBottomNavigationBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final GlobalKey? providerTourKey;
  final GlobalKey? journalTourKey;
  final bool showProvider;
  final bool floating;
  final bool rail;
  final Widget? railHeader;
  final bool native;
  final bool top;
  final Widget? dockAction;

  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.providerTourKey,
    this.journalTourKey,
    this.showProvider = true,
    this.floating = false,
    this.rail = false,
    this.railHeader,
    this.native = false,
    this.top = false,
    this.dockAction,
  });

  static Future<String?> nativeTabDevice() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
    try {
      return await const MethodChannel(
        'cozy_health/navigation',
      ).invokeMethod<String>('supportsNativeTabs');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static List<String> _labels(bool showProvider) => [
    'Home',
    'Activity',
    if (showProvider) 'Provider',
    'Community',
    'Journal',
  ];

  static TextStyle _glassLabelStyle(BuildContext context) {
    const glass = GlassTokens();
    final base = Theme.of(context).textTheme.bodyMedium ?? AppTextStyles.body2;
    return base.copyWith(
      fontSize: glass.labelSize,
      fontWeight: MediaQuery.boldTextOf(context)
          ? FontWeight.bold
          : FontWeight.w600,
    );
  }

  static bool canUseGlass(
    BuildContext context,
    double width, {
    bool showProvider = true,
  }) {
    const glass = GlassTokens();
    final scaler = MediaQuery.textScalerOf(context);
    if (!GlassTokens.enabled ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS) ||
        kIsWeb ||
        MediaQuery.highContrastOf(context) ||
        scaler.scale(glass.labelSize) > glass.maximumScaledLabelSize) {
      return false;
    }
    final labels = _labels(showProvider);
    final safePadding = MediaQuery.viewPaddingOf(context);
    final itemWidth =
        (width - safePadding.horizontal - glass.margins.horizontal) /
        labels.length;
    if (itemWidth < glass.minimumTabWidth) return false;

    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    );
    final style = _glassLabelStyle(context);
    final fits = labels.every((label) {
      painter.text = TextSpan(text: label, style: style);
      painter.layout(maxWidth: itemWidth - 2 * glass.labelInset);
      return !painter.didExceedMaxLines;
    });
    painter.dispose();
    return fits;
  }

  @override
  State<CustomBottomNavigationBar> createState() =>
      _CustomBottomNavigationBarState();
}

class _CustomBottomNavigationBarState extends State<CustomBottomNavigationBar> {
  final _selectedKey = GlobalKey();
  @override
  void didUpdateWidget(covariant CustomBottomNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) _revealSelection();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _revealSelection();
  }

  void _revealSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selectedContext = _selectedKey.currentContext;
      if (!mounted || selectedContext == null) return;
      Scrollable.ensureVisible(
        selectedContext,
        alignment: .5,
        duration: motionDuration(
          context,
          context.cozyColors.wellness.tabDuration,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final compactLabels = MediaQuery.textScalerOf(context).scale(11) <= 13.2;

    final labels = CustomBottomNavigationBar._labels(widget.showProvider);
    final indices = [0, 1, if (widget.showProvider) 2, 3, 4];
    if (widget.rail) return _rail(context, labels, indices);
    if (widget.floating) return _floating(context, labels, indices);
    if (widget.native) {
      return _NativeTabBar(
        key: ValueKey(widget.showProvider),
        destinations: indices,
        selected: widget.currentIndex,
        onSelect: widget.onTap,
        providerTourKey: widget.providerTourKey,
        journalTourKey: widget.journalTourKey,
        top: widget.top,
        dockAction: widget.dockAction,
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        if (CustomBottomNavigationBar.canUseGlass(
          context,
          box.maxWidth,
          showProvider: widget.showProvider,
        )) {
          return _buildGlassBar(context, labels, indices);
        }
        return _buildOpaqueBar(context, labels, indices, compactLabels);
      },
    );
  }

  // Hugeicons free set (stroke rounded). It has no solid icons, so the
  // selected tab is the same drawing with a heavier line. Tinted at paint time.
  static const _glyphs = [
    // Home03
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" viewBox="0 0 24 24" width="24"><path d="M3 11.9896V14.5C3 17.7998 3 19.4497 4.02513 20.4749C5.05025 21.5 6.70017 21.5 10 21.5H14C17.2998 21.5 18.9497 21.5 19.9749 20.4749C21 19.4497 21 17.7998 21 14.5V11.9896C21 10.3083 21 9.46773 20.6441 8.74005C20.2882 8.01237 19.6247 7.49628 18.2976 6.46411L16.2976 4.90855C14.2331 3.30285 13.2009 2.5 12 2.5C10.7991 2.5 9.76689 3.30285 7.70242 4.90855L5.70241 6.46411C4.37533 7.49628 3.71179 8.01237 3.3559 8.74005C3 9.46773 3 10.3083 3 11.9896Z"/><path d="M15 21.5V16.5C15 15.0858 15 14.3787 14.5607 13.9393C14.1213 13.5 13.4142 13.5 12 13.5C10.5858 13.5 9.87868 13.5 9.43934 13.9393C9 14.3787 9 15.0858 9 16.5V21.5"/></svg>',
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" viewBox="0 0 24 24" width="24"><path d="M3 11.9896V14.5C3 17.7998 3 19.4497 4.02513 20.4749C5.05025 21.5 6.70017 21.5 10 21.5H14C17.2998 21.5 18.9497 21.5 19.9749 20.4749C21 19.4497 21 17.7998 21 14.5V11.9896C21 10.3083 21 9.46773 20.6441 8.74005C20.2882 8.01237 19.6247 7.49628 18.2976 6.46411L16.2976 4.90855C14.2331 3.30285 13.2009 2.5 12 2.5C10.7991 2.5 9.76689 3.30285 7.70242 4.90855L5.70241 6.46411C4.37533 7.49628 3.71179 8.01237 3.3559 8.74005C3 9.46773 3 10.3083 3 11.9896Z"/><path d="M15 21.5V16.5C15 15.0858 15 14.3787 14.5607 13.9393C14.1213 13.5 13.4142 13.5 12 13.5C10.5858 13.5 9.87868 13.5 9.43934 13.9393C9 14.3787 9 15.0858 9 16.5V21.5"/></svg>',
    ),
    // DashboardSquare01
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" viewBox="0 0 24 24" width="24"><rect x="3" y="3" width="7" height="7" rx="2.2"/><rect x="14" y="3" width="7" height="7" rx="2.2"/><rect x="3" y="14" width="7" height="7" rx="2.2"/><rect x="14" y="14" width="7" height="7" rx="2.2"/></svg>',
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" viewBox="0 0 24 24" width="24"><rect x="3" y="3" width="7" height="7" rx="2.2"/><rect x="14" y="3" width="7" height="7" rx="2.2"/><rect x="3" y="14" width="7" height="7" rx="2.2"/><rect x="14" y="14" width="7" height="7" rx="2.2"/></svg>',
    ),
    // Doctor01
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" viewBox="0 0 24 24" width="24"><path d="M20 22V19C20 16.1716 20 14.7574 19.1213 13.8787C18.2426 13 16.8284 13 14 13L12 15L10 13C7.17157 13 5.75736 13 4.87868 13.8787C4 14.7574 4 16.1716 4 19V22"/><path d="M16 13V18.5"/><path d="M8.5 13V17M8.5 17C9.60457 17 10.5 17.8954 10.5 19V20M8.5 17C7.39543 17 6.5 17.8954 6.5 19V20"/><path d="M15.5 6.5V5.5C15.5 3.567 13.933 2 12 2C10.067 2 8.5 3.567 8.5 5.5V6.5C8.5 8.433 10.067 10 12 10C13.933 10 15.5 8.433 15.5 6.5Z"/><circle cx="16" cy="19.25" r="0.75"/></svg>',
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" viewBox="0 0 24 24" width="24"><path d="M20 22V19C20 16.1716 20 14.7574 19.1213 13.8787C18.2426 13 16.8284 13 14 13L12 15L10 13C7.17157 13 5.75736 13 4.87868 13.8787C4 14.7574 4 16.1716 4 19V22"/><path d="M16 13V18.5"/><path d="M8.5 13V17M8.5 17C9.60457 17 10.5 17.8954 10.5 19V20M8.5 17C7.39543 17 6.5 17.8954 6.5 19V20"/><path d="M15.5 6.5V5.5C15.5 3.567 13.933 2 12 2C10.067 2 8.5 3.567 8.5 5.5V6.5C8.5 8.433 10.067 10 12 10C13.933 10 15.5 8.433 15.5 6.5Z"/><circle cx="16" cy="19.25" r="0.75"/></svg>',
    ),
    // UserGroup02
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" viewBox="0 0 24 24" width="24"><path d="M8.50012 3.70802C8.19389 3.57422 7.85567 3.5 7.50012 3.5C6.11941 3.5 5.00012 4.61929 5.00012 6C5.00012 6.8178 5.39279 7.54389 5.99988 8"/><path d="M3.37512 16.5C2.61573 16.5 2.00012 15.8588 2.00012 15.0677C2.00012 13.4585 3.66656 11.8492 6.50012 11.5402"/><path d="M15.4999 3.70753C15.8061 3.57374 16.1443 3.49951 16.4999 3.49951C17.8806 3.49951 18.9999 4.6188 18.9999 5.99951C18.9999 6.81731 18.6072 7.5434 18.0001 7.99951"/><path d="M20.6249 16.4995C21.3843 16.4995 21.9999 15.8582 21.9999 15.0672C21.9999 13.458 20.3335 11.8488 17.5001 11.5397"/><circle cx="12" cy="8.5" r="3"/><path d="M12 14.5C8.25 14.5 6 16.6429 6 18.7857C6 19.7325 6.67157 20.5 7.5 20.5H16.5C17.3285 20.5 18 19.7325 18 18.7857C18 16.6429 15.75 14.5 12 14.5Z"/></svg>',
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" viewBox="0 0 24 24" width="24"><path d="M8.50012 3.70802C8.19389 3.57422 7.85567 3.5 7.50012 3.5C6.11941 3.5 5.00012 4.61929 5.00012 6C5.00012 6.8178 5.39279 7.54389 5.99988 8"/><path d="M3.37512 16.5C2.61573 16.5 2.00012 15.8588 2.00012 15.0677C2.00012 13.4585 3.66656 11.8492 6.50012 11.5402"/><path d="M15.4999 3.70753C15.8061 3.57374 16.1443 3.49951 16.4999 3.49951C17.8806 3.49951 18.9999 4.6188 18.9999 5.99951C18.9999 6.81731 18.6072 7.5434 18.0001 7.99951"/><path d="M20.6249 16.4995C21.3843 16.4995 21.9999 15.8582 21.9999 15.0672C21.9999 13.458 20.3335 11.8488 17.5001 11.5397"/><circle cx="12" cy="8.5" r="3"/><path d="M12 14.5C8.25 14.5 6 16.6429 6 18.7857C6 19.7325 6.67157 20.5 7.5 20.5H16.5C17.3285 20.5 18 19.7325 18 18.7857C18 16.6429 15.75 14.5 12 14.5Z"/></svg>',
    ),
    // Book02
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" viewBox="0 0 24 24" width="24"><path d="M15.5 7H8.5M12.499 11H8.49902"/><path d="M20 22H6C4.89543 22 4 21.1046 4 20M4 20C4 18.8954 4.89543 18 6 18H20V6C20 4.11438 20 3.17157 19.4142 2.58579C18.8284 2 17.8856 2 16 2H10C7.17157 2 5.75736 2 4.87868 2.87868C4 3.75736 4 5.17157 4 8V20Z"/><path d="M19.5 18C19.5 18 18.5 18.7628 18.5 20C18.5 21.2372 19.5 22 19.5 22"/></svg>',
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" viewBox="0 0 24 24" width="24"><path d="M15.5 7H8.5M12.499 11H8.49902"/><path d="M20 22H6C4.89543 22 4 21.1046 4 20M4 20C4 18.8954 4.89543 18 6 18H20V6C20 4.11438 20 3.17157 19.4142 2.58579C18.8284 2 17.8856 2 16 2H10C7.17157 2 5.75736 2 4.87868 2.87868C4 3.75736 4 5.17157 4 8V20Z"/><path d="M19.5 18C19.5 18 18.5 18.7628 18.5 20C18.5 21.2372 19.5 22 19.5 22"/></svg>',
    ),
  ];

  /// Tabs down the side, icons only; screen readers still hear their names.
  Widget _rail(BuildContext context, List<String> labels, List<int> indices) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final contrast = MediaQuery.highContrastOf(context);
    final tabs = DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(w.tabRadius),
        border: Border.all(
          color: contrast ? theme.colorScheme.onSurface : w.tabBorder(dark),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, index) in indices.indexed)
              SizedBox.square(
                key: index == 2
                    ? widget.providerTourKey
                    : index == 4
                    ? widget.journalTourKey
                    : null,
                dimension: w.touch,
                child: AppPressable(
                  label: labels[i],
                  selected: index == widget.currentIndex,
                  haptic: false,
                  onPressed: () => widget.onTap(index),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: index != widget.currentIndex
                          ? Colors.transparent
                          : contrast
                          ? theme.colorScheme.primary
                          : w.tabFill(dark),
                      borderRadius: BorderRadius.circular(w.highlightRadius),
                    ),
                    child: Center(
                      child: SvgPicture.string(
                        index == widget.currentIndex
                            ? _glyphs[index].$2
                            : _glyphs[index].$1,
                        width: w.actionIcon,
                        height: w.actionIcon,
                        colorFilter: ColorFilter.mode(
                          index != widget.currentIndex
                              ? (contrast
                                    ? theme.colorScheme.onSurface
                                    : w.tabMuted(dark))
                              : contrast
                              ? theme.colorScheme.onPrimary
                              : w.tabInk(dark),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return SafeArea(
      left: false,
      child: Padding(
        key: const ValueKey('cozy-navigation-rail'),
        padding: EdgeInsets.fromLTRB(0, w.small, w.small, w.small),
        child: SizedBox(
          width: w.touch + 8,
          // Spread out when there is room, and scroll when there is not.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    widget.railHeader ?? const SizedBox.shrink(),
                    tabs,
                    widget.dockAction ?? const SizedBox.shrink(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _floating(
    BuildContext context,
    List<String> labels,
    List<int> indices,
  ) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final contrast = MediaQuery.highContrastOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final style = theme.textTheme.bodyMedium!.copyWith(
      fontSize: w.tabLabel,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
    );
    final duration = motionDuration(context, w.tabDuration);
    final selected = indices.indexOf(widget.currentIndex);
    final height =
        w.tabHeight +
        (scaler.scale(w.tabLabel) - w.tabLabel).clamp(0.0, double.infinity) *
            style.height!;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          w.contentGap,
          w.small,
          w.contentGap,
          w.tabBottom,
        ),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w.barMaxWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(w.tabRadius),
                border: Border.all(
                  color: contrast
                      ? theme.colorScheme.onSurface
                      : w.tabBorder(dark),
                ),
                boxShadow: [
                  BoxShadow(
                    color: w.tabShadow(dark),
                    offset: Offset(0, w.small),
                    blurRadius: w.radius,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: w.tabInset,
                  vertical: w.small,
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final painter = TextPainter(
                      textDirection: Directionality.of(context),
                      textScaler: scaler,
                      maxLines: 1,
                    );
                    final widths = <double>[];
                    for (final label in labels) {
                      painter.text = TextSpan(text: label, style: style);
                      painter.layout();
                      widths.add(
                        painter.width.ceilToDouble().clamp(
                          w.touch,
                          double.infinity,
                        ),
                      );
                    }
                    painter.dispose();
                    // Keep the board's equal inactive slots wherever the labels fit.
                    // Reserve longer labels first, then split the remaining width.
                    if (selected >= 0) {
                      widths[selected] = widths[selected].clamp(
                        w.highlightWidth,
                        double.infinity,
                      );
                      var remaining = box.maxWidth - widths[selected];
                      final inactive = [
                        for (var i = 0; i < widths.length; i++)
                          if (i != selected) i,
                      ]..sort((a, b) => widths[b].compareTo(widths[a]));
                      for (final (position, index) in inactive.indexed) {
                        final share = remaining / (inactive.length - position);
                        if (widths[index] < share) widths[index] = share;
                        remaining -= widths[index];
                      }
                    }
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Stack(
                        children: [
                          if (selected >= 0)
                            AnimatedPositionedDirectional(
                              key: const ValueKey('tab-highlight'),
                              start: widths
                                  .take(selected)
                                  .fold<double>(0, (a, b) => a + b),
                              top: 0,
                              width: widths[selected],
                              height: height,
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: contrast
                                      ? theme.colorScheme.primary
                                      : w.tabFill(dark),
                                  borderRadius: BorderRadius.circular(
                                    w.highlightRadius,
                                  ),
                                ),
                              ),
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(indices.length, (i) {
                              final index = indices[i];
                              final active = i == selected;
                              final ink = contrast
                                  ? (active
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.onSurface)
                                  : (active
                                        ? w.tabInk(dark)
                                        : w.tabMuted(dark));
                              final glyph = _glyphs[index];
                              return SizedBox(
                                key: index == 2
                                    ? widget.providerTourKey
                                    : index == 4
                                    ? widget.journalTourKey
                                    : null,
                                width: widths[i],
                                height: height,
                                child: AppPressable(
                                  key: active ? _selectedKey : null,
                                  label: labels[i],
                                  selected: active,
                                  haptic: false,
                                  onPressed: () => widget.onTap(index),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SvgPicture.string(
                                        active ? glyph.$2 : glyph.$1,
                                        width: w.actionIcon,
                                        height: w.actionIcon,
                                        colorFilter: ColorFilter.mode(
                                          ink,
                                          BlendMode.srcIn,
                                        ),
                                      ),
                                      SizedBox(height: w.tight),
                                      Text(
                                        labels[i],
                                        maxLines: 1,
                                        style: style.copyWith(
                                          color: ink,
                                          fontWeight:
                                              active ||
                                                  MediaQuery.boldTextOf(context)
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassBar(
    BuildContext context,
    List<String> labels,
    List<int> indices,
  ) {
    const glass = GlassTokens();
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final radius = BorderRadius.circular(glass.radius);
    return SafeArea(
      top: false,
      maintainBottomViewPadding: true,
      child: Padding(
        padding: glass.margins,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [glass.shadow(theme.brightness)],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: glass.blurSigma,
                sigmaY: glass.blurSigma,
              ),
              child: Container(
                key: const ValueKey('cozy-glass-navigation'),
                height: glass.height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [glass.tintTop(brightness), glass.tint(brightness)],
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final selected = indices.indexOf(widget.currentIndex);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < labels.length; i++)
                              Expanded(
                                child: _buildNavItem(
                                  context,
                                  indices[i],
                                  labels[i],
                                  glassInk: glass.labelInk(
                                    brightness,
                                    selected: selected == i,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) => LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  glass.highlight(brightness),
                                  glass.rim(brightness),
                                ],
                              ).createShader(bounds),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: radius,
                                  border: Border.all(
                                    color: AppColors.white,
                                    width: glass.rimWidth,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOpaqueBar(
    BuildContext context,
    List<String> labels,
    List<int> indices,
    bool compactLabels,
  ) {
    final theme = Theme.of(context);
    final navTheme = theme.bottomNavigationBarTheme;
    final dividerColor = theme.dividerTheme.color;
    final surface = navTheme.backgroundColor ?? theme.colorScheme.surface;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: (dividerColor ?? AppColors.border).withValues(alpha: .5),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              SizedBox(
                height:
                    (compactLabels ? 84 : 72) +
                    (MediaQuery.textScalerOf(context).scale(11) - 11).clamp(
                          0,
                          double.infinity,
                        ) *
                        2,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final widths = <double>[];
                    for (final label in labels) {
                      final painter = TextPainter(
                        text: TextSpan(
                          text: label,
                          style: AppTextStyles.body2.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                      )..layout();
                      widths.add(
                        (painter.width + 24).clamp(64, double.infinity),
                      );
                      painter.dispose();
                    }
                    final total = widths.fold<double>(0, (a, b) => a + b);
                    final extra = total < box.maxWidth
                        ? (box.maxWidth - total) / widths.length
                        : 0.0;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < labels.length; i++)
                            SizedBox(
                              width: compactLabels
                                  ? box.maxWidth / labels.length
                                  : widths[i] + extra,
                              key: indices[i] == widget.currentIndex
                                  ? _selectedKey
                                  : null,
                              child: _buildNavItem(
                                context,
                                indices[i],
                                labels[i],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    String label, {
    Color? glassInk,
  }) {
    final isSelected = widget.currentIndex == index;
    final navTheme = Theme.of(context).bottomNavigationBarTheme;
    final scheme = Theme.of(context).colorScheme;
    final selectedColor = context.cozyColors.recording.controlColor(
      navTheme.selectedItemColor ?? scheme.primary,
      navTheme.backgroundColor ?? scheme.surface,
      scheme.onSurface,
    );
    final unselectedColor =
        navTheme.unselectedItemColor ?? Theme.of(context).colorScheme.onSurface;
    final ink = glassInk ?? (isSelected ? selectedColor : unselectedColor);
    final labelStyle = glassInk == null
        ? AppTextStyles.body2.copyWith(
            fontSize: 12,
            height: 1.1,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          )
        : CustomBottomNavigationBar._glassLabelStyle(context);

    return AppPressable(
      key: switch (index) {
        2 => widget.providerTourKey,
        4 => widget.journalTourKey,
        _ => null,
      },
      selected: isSelected,
      label: label,
      onPressed: () => widget.onTap(index),
      child: Container(
        alignment: glassInk == null ? null : Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              key: isSelected && glassInk != null
                  ? const ValueKey('cozy-glass-selection-lens')
                  : null,
              duration: motionDuration(
                context,
                const Duration(milliseconds: 200),
              ),
              width: const GlassTokens().lensWidth,
              height: const GlassTokens().lensHeight,
              decoration: BoxDecoration(
                color: isSelected
                    ? const GlassTokens().lens(glassInk ?? selectedColor)
                    : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: SvgPicture.string(
                  isSelected ? _glyphs[index].$2 : _glyphs[index].$1,
                  width: 24,
                  height: 24,
                  colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: labelStyle.copyWith(color: ink),
              textAlign: TextAlign.center,
              maxLines: MediaQuery.textScalerOf(context).scale(11) <= 13.2
                  ? 2
                  : 1,
            ),
          ],
        ),
      ),
    );
  }
}

class _NativeTabBar extends StatefulWidget {
  const _NativeTabBar({
    super.key,
    required this.destinations,
    required this.selected,
    required this.onSelect,
    required this.providerTourKey,
    required this.journalTourKey,
    required this.top,
    required this.dockAction,
  });

  final List<int> destinations;
  final int selected;
  final void Function(int) onSelect;
  final GlobalKey? providerTourKey;
  final GlobalKey? journalTourKey;
  final bool top;
  final Widget? dockAction;

  @override
  State<_NativeTabBar> createState() => _NativeTabBarState();
}

class _NativeTabBarState extends State<_NativeTabBar> {
  MethodChannel? _channel;

  Map<String, Object> get _configuration => {
    'destinations': widget.destinations,
    'selected': widget.selected,
    'dark': Theme.of(context).brightness == Brightness.dark,
    'accent': Theme.of(context).colorScheme.primary.toARGB32(),
  };

  @override
  void didUpdateWidget(covariant _NativeTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _updateNativeTabBar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateNativeTabBar();
  }

  Future<void> _updateNativeTabBar() async {
    final channel = _channel;
    if (channel == null) return;
    try {
      await channel.invokeMethod<void>('update', _configuration);
    } on MissingPluginException {
      // The embedded view can be disposed before the update is delivered.
    }
  }

  void _connect(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    _channel = MethodChannel('cozy_health/native_tabs/$id');
    _channel!.setMethodCallHandler((call) async {
      final destination = call.arguments;
      if (mounted &&
          call.method == 'select' &&
          destination is int &&
          widget.destinations.contains(destination)) {
        widget.onSelect(destination);
      }
    });
    _updateNativeTabBar();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: widget.top,
    bottom: !widget.top,
    minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 60,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    UiKitView(
                      viewType: 'cozy_health/native_tabs',
                      onPlatformViewCreated: _connect,
                      layoutDirection: Directionality.of(context),
                      creationParams: _configuration,
                      creationParamsCodec: const StandardMessageCodec(),
                    ),
                    for (final (tab, tourKey) in [
                      (2, widget.providerTourKey),
                      (4, widget.journalTourKey),
                    ])
                      if (tourKey != null && widget.destinations.contains(tab))
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final width =
                                constraints.maxWidth /
                                widget.destinations.length;
                            final index = widget.destinations.indexOf(tab);
                            return Stack(
                              children: [
                                PositionedDirectional(
                                  start: width * index,
                                  width: width,
                                  top: 0,
                                  bottom: 0,
                                  child: IgnorePointer(
                                    child: SizedBox(key: tourKey),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                  ],
                ),
              ),
            ),
            if (widget.dockAction case final action?) ...[
              const SizedBox(width: 8),
              action,
            ],
          ],
        ),
      ),
    ),
  );
}

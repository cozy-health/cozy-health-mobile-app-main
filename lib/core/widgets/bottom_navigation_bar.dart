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
import '../../gen/assets.gen.dart';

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
    final assets = [
      Assets.svg.home,
      Assets.svg.activity,
      if (widget.showProvider) Assets.svg.community,
      Assets.svg.community,
      'assets/svg/journal_nav.svg',
    ];
    return LayoutBuilder(
      builder: (context, box) {
        if (CustomBottomNavigationBar.canUseGlass(
          context,
          box.maxWidth,
          showProvider: widget.showProvider,
        )) {
          return _buildGlassBar(context, labels, indices, assets);
        }
        return _buildOpaqueBar(context, labels, indices, assets, compactLabels);
      },
    );
  }

  // SetHome1 exports the same glyphs for both themes. Tint at paint time.
  static const _glyphs = [
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.700" viewBox="0 0 24 24" width="24"><path d="M4 11l8-7 8 7v9h-5v-6H9v6H4z"></path></svg>',
      '<svg fill="black" height="24" viewBox="0 0 24 24" width="24"><path d="M10.8 3.6a1.9 1.9 0 012.4 0l7 5.800c.500.4.800 1 .8 1.600V19a2 2 0 01-2 2h-3.500a1 1 0 01-1-1v-4.500a1 1 0 00-1-1h-3a1 1 0 00-1 1V20a1 1 0 01-1 1H5a2 2 0 01-2-2v-8c0-.6.3-1.2.8-1.600z" fill-rule="evenodd"></path></svg>',
    ),
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.700" viewBox="0 0 24 24" width="24"><path d="M4 5h16v5H4zM4 14h7v5H4zM14 14h6v5h-6z"></path></svg>',
      '<svg fill="black" height="24" viewBox="0 0 24 24" width="24"><path d="M5 4h14a2 2 0 012 2v3a2 2 0 01-2 2H5a2 2 0 01-2-2V6a2 2 0 012-2zM5 13h4.5a2 2 0 012 2v3a2 2 0 01-2 2H5a2 2 0 01-2-2v-3a2 2 0 012-2zM14.5 13H19a2 2 0 012 2v3a2 2 0 01-2 2h-4.500a2 2 0 01-2-2v-3a2 2 0 012-2z" fill-rule="evenodd"></path></svg>',
    ),
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.700" viewBox="0 0 24 24" width="24"><path d="M4 8h16v12H4zM9 8V4h6v4M12 11v6M9 14h6"></path></svg>',
      '<svg fill="black" height="24" viewBox="0 0 24 24" width="24"><path d="M9.500 3h5A1.500 1.500 0 0116 4.500V7h3a2 2 0 012 2v10a2 2 0 01-2 2H5a2 2 0 01-2-2V9a2 2 0 012-2h3V4.500A1.500 1.500 0 019.500 3zM10 5v2h4V5zM11 10.500V13H8.500v2H11v2.500h2V15h2.500v-2H13v-2.500z" fill-rule="evenodd"></path></svg>',
    ),
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.700" viewBox="0 0 24 24" width="24"><path d="M9 11a3 3 0 100-6 3 3 0 000 6zM3 20a6 6 0 0112 0M17 11a2.5 2.5 0 100-5M17 14a5 5 0 014 5"></path></svg>',
      '<svg fill="black" height="24" viewBox="0 0 24 24" width="24"><path d="M9 4a3.800 3.800 0 110 7.600A3.800 3.800 0 019 4zM9 13c3.900 0 7 2.700 7 6.200 0 .500-.4.800-.9.800H2.900c-.5 0-.9-.3-.9-.8C2 15.700 5.100 13 9 13zM16.500 5.200a3.200 3.200 0 110 6.200 5.600 5.600 0 000-6.200zM17 13.200c2.900.3 5 2.500 5 5.400 0 .500-.4.800-.9.800h-3.300c0-2.400-1-4.600-2.700-6.100z" fill-rule="evenodd"></path></svg>',
    ),
    (
      '<svg fill="none" height="24" stroke="black" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.700" viewBox="0 0 24 24" width="24"><path d="M6 3h12v18H6zM9 8h6M9 12h6M9 16h3"></path></svg>',
      '<svg fill="black" height="24" viewBox="0 0 24 24" width="24"><path d="M7 2.500h10a2 2 0 012 2v15a2 2 0 01-2 2H7a2 2 0 01-2-2v-15a2 2 0 012-2zM8.500 7v1.800h7V7zM8.500 11.100v1.800h7v-1.800zM8.500 15.200V17H13v-1.800z" fill-rule="evenodd"></path></svg>',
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
    List<String> assets,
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
                                  assets[i],
                                  glassInk: glass.labelInk(
                                    brightness,
                                    selected: selected == i,
                                  ),
                                  icon: indices[i] == 2
                                      ? Icons.medical_services_outlined
                                      : null,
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
    List<String> assets,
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
                                assets[i],
                                icon: indices[i] == 2
                                    ? Icons.medical_services_outlined
                                    : null,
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
    String label,
    String assetPath, {
    IconData? icon,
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
                child: icon != null
                    ? Icon(icon, size: 24, color: ink)
                    : SvgPicture.asset(
                        assetPath,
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

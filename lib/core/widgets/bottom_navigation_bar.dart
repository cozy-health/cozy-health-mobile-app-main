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
        duration: motionDuration(context, const Duration(milliseconds: 200)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final navTheme = Theme.of(context).bottomNavigationBarTheme;
    final dividerColor = Theme.of(context).dividerTheme.color;
    final compactLabels = MediaQuery.textScalerOf(context).scale(11) <= 13.2;

    final labels = CustomBottomNavigationBar._labels(widget.showProvider);
    final indices = [0, 1, if (widget.showProvider) 2, 3, 4];
    if (widget.native && !widget.rail) {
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
    if (widget.rail) {
      return Container(
        key: const ValueKey('cozy-navigation-rail'),
        width: compactLabels ? 72 : 88,
        decoration: BoxDecoration(
          color: navTheme.backgroundColor,
          border: Border(
            left: BorderSide(
              color: (dividerColor ?? AppColors.border).withValues(alpha: .4),
            ),
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            children: [
              if (widget.railHeader case final header?) ...[
                header,
                const Divider(indent: 10, endIndent: 10, height: 24),
              ],
              for (var i = 0; i < labels.length; i++)
                _buildNavItem(
                  context,
                  indices[i],
                  labels[i],
                  assets[i],
                  icon: indices[i] == 2
                      ? Icons.medical_services_outlined
                      : null,
                ),
            ],
          ),
        ),
      );
    }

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
                    final itemWidth = box.maxWidth / labels.length;
                    final selected = indices.indexOf(widget.currentIndex);
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (selected >= 0)
                          AnimatedPositionedDirectional(
                            key: const ValueKey('cozy-glass-selection-lens'),
                            duration: motionDuration(
                              context,
                              glass.lensDuration,
                            ),
                            curve: Curves.easeOutCubic,
                            start: selected * itemWidth + glass.lensInset,
                            top: glass.lensInset,
                            width: itemWidth - 2 * glass.lensInset,
                            height: glass.lensHeight,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: glass.lens(
                                    glass.labelInk(brightness, selected: true),
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ),
                          ),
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
              duration: motionDuration(
                context,
                const Duration(milliseconds: 200),
              ),
              width: 42,
              height: 30,
              decoration: BoxDecoration(
                color: isSelected && glassInk == null
                    ? selectedColor.withValues(alpha: .12)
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

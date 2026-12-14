import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';
import '../theme/cozy_colors.dart';
import '../utils/motion.dart';
import 'app_pressable.dart';
import '../theme/app_text_styles.dart';
import '../../gen/assets.gen.dart';

class CustomBottomNavigationBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final GlobalKey? providerTourKey;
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

    final labels = [
      'Home',
      'Activity',
      if (widget.showProvider) 'Provider',
      'Community',
      'Settings',
    ];
    final indices = [0, 1, if (widget.showProvider) 2, 3, 4];
    if (widget.native && !widget.rail) {
      return _NativeTabBar(
        key: ValueKey(widget.showProvider),
        destinations: indices,
        selected: widget.currentIndex,
        onSelect: widget.onTap,
        providerTourKey: widget.providerTourKey,
        top: widget.top,
        dockAction: widget.dockAction,
      );
    }
    final assets = [
      Assets.svg.home,
      Assets.svg.activity,
      if (widget.showProvider) Assets.svg.community,
      Assets.svg.community,
      Assets.svg.settings,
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

    final theme = Theme.of(context);
    final surface = navTheme.backgroundColor ?? theme.colorScheme.surface;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 6, 12, 8),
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
                            fontSize: 11,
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

    return AppPressable(
      key: index == 2 ? widget.providerTourKey : null,
      selected: isSelected,
      label: label,
      onPressed: () => widget.onTap(index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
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
                color: isSelected ? selectedColor.withValues(alpha: .12) : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: icon != null
                    ? Icon(
                        icon,
                        size: 24,
                        color: isSelected ? selectedColor : unselectedColor,
                      )
                    : SvgPicture.asset(
                        assetPath,
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          isSelected ? selectedColor : unselectedColor,
                          BlendMode.srcIn,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppTextStyles.body2.copyWith(
                color: isSelected ? selectedColor : unselectedColor,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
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
    required this.top,
    required this.dockAction,
  });

  final List<int> destinations;
  final int selected;
  final void Function(int) onSelect;
  final GlobalKey? providerTourKey;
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
    minimum: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                    if (widget.providerTourKey != null &&
                        widget.destinations.contains(2))
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width =
                              constraints.maxWidth / widget.destinations.length;
                          final index = widget.destinations.indexOf(2);
                          return Stack(
                            children: [
                              PositionedDirectional(
                                start: width * index,
                                width: width,
                                top: 0,
                                bottom: 0,
                                child: IgnorePointer(
                                  child: SizedBox(key: widget.providerTourKey),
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

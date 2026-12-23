import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/widgets/cozy_glass_shortcut.dart';
import '../../../../core/services/feature_flags_service.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'package:cozy_health/features/activity/presentation/screens/activity_screens.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import '../../../../core/security_gate.dart';
import '../../../journal/presentation/screens/journal_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/theme/glass_tokens.dart';
import 'package:go_router/go_router.dart';
import '../widgets/quick_actions_sheet.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/bottom_navigation_bar.dart';
import 'home_screen.dart';
import '../widgets/feature_tour.dart';
import '../../../crisis/presentation/widgets/crisis_fab.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.notificationFocus});
  final String? notificationFocus;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _scrolling = ValueNotifier(false);
  int _currentIndex = 0;
  final Set<int> _visitedTabs = {0};
  String? _nativeTabDevice;

  final _tourTargets = FeatureTourTargets();
  late final List<Widget> _screens = [
    HomeScreen(
      tourTargets: _tourTargets,
      notificationFocus: widget.notificationFocus,
    ),
    const ActivityScreen(),
    const ProviderHubScreen(),
    const CommunityHubScreen(),
    const SecurityGate(
      journal: true,
      journalRoot: true,
      child: JournalScreen(),
    ),
  ];

  static const _journalTab = 4;
  static const _composerHeight = 76.0;

  @override
  void initState() {
    super.initState();
    _loadNativeTabs();
  }

  // Opening the keyboard can end a scroll in the middle of layout, when
  // nothing may rebuild. Wait for that frame to finish.
  void _setScrolling(bool value) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrolling.value = value;
      });
    } else {
      _scrolling.value = value;
    }
  }

  Future<void> _loadNativeTabs() async {
    final device = await CustomBottomNavigationBar.nativeTabDevice();
    if (mounted && device != null) setState(() => _nativeTabDevice = device);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FeatureFlagsService.instance,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final rail =
              _nativeTabDevice != 'pad' &&
              CozyDuoLayout.sideControls(context, box.biggest);
          final nativeTabs =
              _nativeTabDevice != null &&
              !rail &&
              !MediaQuery.highContrastOf(context) &&
              MediaQuery.textScalerOf(context).scale(12) <= 17;
          final topTabs =
              nativeTabs && _nativeTabDevice == 'pad' && box.maxWidth >= 760;
          final floatingBottomTabs = nativeTabs && !topTabs;
          final flutterGlass =
              !nativeTabs &&
              !rail &&
              CustomBottomNavigationBar.canUseGlass(context, box.maxWidth);
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          final extendBody = floatingBottomTabs || flutterGlass;
          const glass = GlassTokens();
          final canvas = context.cozyColors.wellness.canvas(
            Theme.of(context).brightness,
            MediaQuery.highContrastOf(context),
          );
          final glassFadeHeight =
              glass.margins.bottom + MediaQuery.viewPaddingOf(context).bottom;
          final flutterBarClearance = flutterGlass
              ? glass.height +
                    glass.margins.vertical +
                    MediaQuery.paddingOf(context).bottom
              : 0.0;
          final glassHome =
              floatingBottomTabs &&
              _nativeTabDevice == 'phone' &&
              _currentIndex == 0;
          final showShortcuts = !keyboardOpen;
          final dockActions =
              floatingBottomTabs && showShortcuts && box.maxWidth >= 370;
          final navigation = CustomBottomNavigationBar(
            rail: rail,
            railHeader: rail && showShortcuts ? _railShortcuts(context) : null,
            providerTourKey: _tourTargets.provider,
            journalTourKey: _tourTargets.journal,
            currentIndex: _currentIndex,
            onTap: _selectTab,
            native: nativeTabs,
            top: topTabs,
            dockAction: dockActions
                ? SizedBox.square(
                    key: const ValueKey('quick-actions-control'),
                    dimension: 54,
                    child: glassHome
                        ? _glassActions(context)
                        : GestureDetector(
                            onLongPress: () =>
                                context.push(AppRouter.crisisContact),
                            child: IconButton.filledTonal(
                              tooltip: 'Actions',
                              onPressed: () => _showQuickActionsSheet(context),
                              icon: const Icon(Icons.grid_view_rounded),
                            ),
                          ),
                  )
                : null,
          );
          return Scaffold(
            backgroundColor: canvas,
            extendBody: extendBody,
            appBar: topTabs
                ? PreferredSize(
                    preferredSize: const Size.fromHeight(68),
                    child: navigation,
                  )
                : null,
            body: Row(
              textDirection: TextDirection.ltr,
              children: [
                Expanded(
                  key: const ValueKey('main-content-pane'),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (note) {
                      if (note is ScrollStartNotification) {
                        _setScrolling(true);
                      } else if (note is ScrollEndNotification) {
                        _setScrolling(false);
                      }
                      return false;
                    },
                    child: CozySafePane(
                      enabled:
                          _currentIndex >= 3 ||
                          (_currentIndex < 2 &&
                              (CozyDuoLayout.separatingFold(context)?.width ??
                                      0) >
                                  box.maxWidth / 2),
                      child: SafeArea(
                        bottom: rail,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SizedBox.expand(
                              key: const ValueKey('main-tab-content'),
                              child: WellnessFloatingNavigation(
                                enabled: extendBody,
                                child: IndexedStack(
                                  index: _currentIndex,
                                  children: [
                                    for (
                                      var index = 0;
                                      index < _screens.length;
                                      index++
                                    )
                                      TickerMode(
                                        enabled: index == _currentIndex,
                                        child: _visitedTabs.contains(index)
                                            ? _screens[index]
                                            : const SizedBox.shrink(),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            if (flutterGlass && !keyboardOpen)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: glassFadeHeight,
                                child: IgnorePointer(
                                  key: const ValueKey(
                                    'flutter-glass-bottom-fade',
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          canvas.withValues(
                                            alpha: glass.bottomFadeStartAlpha,
                                          ),
                                          canvas,
                                          canvas,
                                        ],
                                        stops: [
                                          0,
                                          glass.margins.bottom /
                                              glassFadeHeight,
                                          1,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (floatingBottomTabs && !glassHome)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height:
                                    76 +
                                    MediaQuery.viewPaddingOf(context).bottom,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Theme.of(context)
                                              .scaffoldBackgroundColor
                                              .withValues(alpha: 0),
                                          Theme.of(context)
                                              .scaffoldBackgroundColor
                                              .withValues(alpha: .16),
                                          Theme.of(context)
                                              .scaffoldBackgroundColor
                                              .withValues(alpha: .68),
                                        ],
                                        stops: const [0, .64, 1],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (!rail && showShortcuts) ...[
                              Positioned(
                                right:
                                    context.cozyColors.wellness.floatingInset,
                                bottom:
                                    context.cozyColors.wellness.floatingInset +
                                    // Sits above the provider message box.
                                    (_currentIndex == 2 ? _composerHeight : 0) +
                                    (floatingBottomTabs
                                        ? 66 +
                                              MediaQuery.viewPaddingOf(
                                                context,
                                              ).bottom
                                        : flutterBarClearance),
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: _scrolling,
                                  builder: (context, scrolling, child) =>
                                      AnimatedScale(
                                        scale: scrolling ? .7 : 1,
                                        alignment: Alignment.bottomRight,
                                        duration: motionDuration(
                                          context,
                                          const Duration(milliseconds: 200),
                                        ),
                                        child: child,
                                      ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (glassHome)
                                        CozyGlassShortcut(
                                          key: _tourTargets.crisis,
                                          label: 'Contact next of kin',
                                          symbol: 'heart',
                                          onPressed: () => context.push(
                                            AppRouter.crisisContact,
                                          ),
                                          secondaryLabel: 'Quick calm',
                                          onLongPress: () =>
                                              showQuickCalm(context),
                                        )
                                      else
                                        CrisisFab(key: _tourTargets.crisis),
                                      if (!dockActions) ...[
                                        SizedBox(
                                          height: context
                                              .cozyColors
                                              .wellness
                                              .floatingGap,
                                        ),
                                        if (glassHome)
                                          KeyedSubtree(
                                            key: const ValueKey(
                                              'quick-actions-control',
                                            ),
                                            child: _glassActions(context),
                                          )
                                        else
                                          Semantics(
                                            button: true,
                                            label: 'Open quick actions',
                                            hint:
                                                'Includes your next-of-kin shortcut',
                                            onTap: () =>
                                                _showQuickActionsSheet(context),
                                            onLongPress: () => context.push(
                                              AppRouter.crisisContact,
                                            ),
                                            excludeSemantics: true,
                                            child: Tooltip(
                                              message: 'Open quick actions',
                                              triggerMode:
                                                  TooltipTriggerMode.manual,
                                              child: GestureDetector(
                                                onLongPress: () => context.push(
                                                  AppRouter.crisisContact,
                                                ),
                                                child: AppPressable(
                                                  label: 'Actions',
                                                  onPressed: () =>
                                                      _showQuickActionsSheet(
                                                        context,
                                                      ),
                                                  child: Container(
                                                    key: const ValueKey(
                                                      'quick-actions-control',
                                                    ),
                                                    constraints: BoxConstraints(
                                                      minHeight: context
                                                          .cozyColors
                                                          .wellness
                                                          .touch,
                                                    ),
                                                    padding: EdgeInsets.all(
                                                      context
                                                          .cozyColors
                                                          .wellness
                                                          .contentGap,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Theme.of(
                                                        context,
                                                      ).colorScheme.primary,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            context
                                                                .cozyColors
                                                                .wellness
                                                                .tileRadius,
                                                          ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .grid_view_rounded,
                                                          size: context
                                                              .cozyColors
                                                              .wellness
                                                              .actionIcon,
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onPrimary,
                                                        ),
                                                        SizedBox(
                                                          width: context
                                                              .cozyColors
                                                              .wellness
                                                              .small,
                                                        ),
                                                        Text(
                                                          'Actions',
                                                          style: Theme.of(context)
                                                              .textTheme
                                                              .labelLarge
                                                              ?.copyWith(
                                                                color: Theme.of(
                                                                  context,
                                                                ).colorScheme.onPrimary,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (rail) navigation,
              ],
            ),
            bottomNavigationBar: rail || topTabs
                ? null
                : flutterGlass
                ? Visibility(
                    visible: !keyboardOpen,
                    maintainState: true,
                    maintainAnimation: true,
                    maintainSize: true,
                    child: navigation,
                  )
                : navigation,
          );
        },
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    AppHaptics.selection();
    setState(() {
      // Leaving the journal closes it, which locks a PIN-protected journal.
      if (_currentIndex == _journalTab) _visitedTabs.remove(_journalTab);
      _currentIndex = index;
      _visitedTabs.add(index);
    });
  }

  Widget _glassActions(BuildContext context) => CozyGlassShortcut(
    label: 'Actions',
    symbol: 'square.grid.2x2',
    onPressed: () => _showQuickActionsSheet(context),
    secondaryLabel: 'Contact next of kin',
    onLongPress: () => context.push(AppRouter.crisisContact),
  );

  Widget _railShortcuts(BuildContext context) => Column(
    children: [
      IconButton.filled(
        key: const ValueKey('rail-add'),
        tooltip: 'New check-in or journal entry',
        onPressed: () => _showCreateSheet(context),
        icon: const Icon(Icons.add_rounded),
      ),
      const SizedBox(height: 4),
      TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(vertical: 4),
        ),
        onPressed: () => _showQuickActionsSheet(context, includeSupport: true),
        child: const Text('Actions', key: ValueKey('quick-actions-control')),
      ),
      const SizedBox(height: 4),
      CrisisFab(key: _tourTargets.crisis),
    ],
  );

  Future<void> _showCreateSheet(BuildContext context) async {
    final route = await showWellnessSheet<String>(
      context: context,
      builder: (sheetContext) => WellnessSheet(
        title: 'Add to your day',
        children: [
          WellnessSheetOption(
            label: 'Mood check-in',
            onPressed: () =>
                Navigator.of(sheetContext).pop(AppRouter.moodFeeling),
          ),
          WellnessSheetOption(
            label: 'New journal entry',
            onPressed: () =>
                Navigator.of(sheetContext).pop(AppRouter.journalCompose),
          ),
        ],
      ),
    );
    if (context.mounted && route != null) context.push(route);
  }

  void _showQuickActionsSheet(
    BuildContext context, {
    bool includeSupport = false,
  }) {
    showQuickActionsSheet(
      context,
      onMood: () => context.push(AppRouter.moodFeeling),
      onJournal: () => context.push(AppRouter.journal),
      onProvider: () => _selectTab(2),
      onBreathe: () => context.push(AppRouter.breathing),
      onGround: includeSupport ? () => context.push(AppRouter.grounding) : null,
      onContact: () => context.push(AppRouter.crisisContact),
    );
  }
}

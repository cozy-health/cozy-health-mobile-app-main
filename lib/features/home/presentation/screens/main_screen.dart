import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/services/feature_flags_service.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'package:cozy_health/features/activity/presentation/screens/activity_screens.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import '../../../../core/security_gate.dart';
import '../../../journal/presentation/screens/journal_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../../core/theme/cozy_colors.dart';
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
  bool _chatOpen = false;
  int _previousTab = 0;
  void _leaveChat() => _selectTab(_previousTab);

  final _tourTargets = FeatureTourTargets();
  late final List<Widget> _screens = [
    HomeScreen(
      tourTargets: _tourTargets,
      notificationFocus: widget.notificationFocus,
    ),
    const ActivityScreen(),
    ProviderHubScreen(
      onLeaveChat: _leaveChat,
      onChatChanged: (open) {
        if (mounted && open != _chatOpen) setState(() => _chatOpen = open);
      },
    ),
    const CommunityHubScreen(),
    const SecurityGate(
      journal: true,
      journalRoot: true,
      child: JournalScreen(),
    ),
  ];

  static const _journalTab = 4;

  @override
  void dispose() {
    _scrolling.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FeatureFlagsService.instance,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final inChat = _currentIndex == 2 && _chatOpen;
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          final canvas = context.cozyColors.wellness.canvas(
            Theme.of(context).brightness,
            MediaQuery.highContrastOf(context),
          );
          final showShortcuts = !keyboardOpen && !inChat;
          final navigation = CustomBottomNavigationBar(
            floating: true,
            providerTourKey: _tourTargets.provider,
            journalTourKey: _tourTargets.journal,
            currentIndex: _currentIndex,
            onTap: _selectTab,
          );
          return PopScope(
            canPop: !inChat,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && inChat) _leaveChat();
            },
            child: Scaffold(
              backgroundColor: canvas,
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
                          bottom: inChat,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              SizedBox.expand(
                                key: const ValueKey('main-tab-content'),
                                child: WellnessFloatingNavigation(
                                  enabled: false,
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
                              if (showShortcuts) ...[
                                Positioned(
                                  right:
                                      context.cozyColors.wellness.floatingInset,
                                  bottom:
                                      context.cozyColors.wellness.floatingInset,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        CrisisFab(key: _tourTargets.crisis),
                                        SizedBox(
                                          height: context
                                              .cozyColors
                                              .wellness
                                              .floatingGap,
                                        ),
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
                                                        Icons.grid_view_rounded,
                                                        size: context
                                                            .cozyColors
                                                            .wellness
                                                            .actionIcon,
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.onPrimary,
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
                                                              color:
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onPrimary,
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
                ],
              ),
              bottomNavigationBar: inChat || keyboardOpen ? null : navigation,
            ),
          );
        },
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    AppHaptics.light();
    if (index == 2) _previousTab = _currentIndex;
    setState(() {
      // Leaving the journal closes it, which locks a PIN-protected journal.
      if (_currentIndex == _journalTab) _visitedTabs.remove(_journalTab);
      _currentIndex = index;
      _visitedTabs.add(index);
    });
  }

  void _showQuickActionsSheet(BuildContext context) {
    showQuickActionsSheet(
      context,
      onMood: () => context.push(AppRouter.moodFeeling),
      onJournal: () => context.push(AppRouter.journal),
      onProvider: () => _selectTab(2),
      onBreathe: () => context.push(AppRouter.breathing),
      onGround: MediaQuery.sizeOf(context).width >= 720
          ? () => context.push(AppRouter.grounding)
          : null,
      onContact: () => context.push(AppRouter.crisisContact),
    );
  }
}

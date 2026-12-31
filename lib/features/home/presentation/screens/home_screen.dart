import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/startup_cover.dart';
import 'dart:async';
import '../../../../core/repositories/streak_repository.dart';
import '../../../../core/services/streak_controller.dart';
import '../../../settings/data/wellness_progress.dart';
import '../../../settings/presentation/screens/achievements_screen.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/mood_artwork.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import '../../../../core/data/demo_mode.dart';
import '../widgets/mood_chips_row.dart';
import '../widgets/home_design_widgets.dart';
import '../widgets/streak_screen_widgets.dart';
import '../widgets/trophy_celebration.dart';
import '../../../../core/widgets/streak_fire.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/theme/wellness_tokens.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/sync_queue_badge.dart';
import '../../../../core/widgets/background_restore_badge.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/app_button.dart';

import '../widgets/feature_tour.dart';
import 'package:flutter/material.dart';

import '../widgets/preference_suggestions.dart';
import '../../../../core/widgets/affirmation_panel.dart';
import '../../../../core/services/affirmation_controller.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/repositories/home_repository.dart';
import '../../../../core/api/auth_token_service.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/services/guest_session_service.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/repositories/journal_repository.dart';
import '../../../../core/services/user_data_fetcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/repositories/mood_repository.dart';
import '../../../../core/models/mood_entry.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../features/settings/data/profile_repository.dart';
import '../../../../features/notifications/presentation/widgets/notification_bell.dart';

enum HomeDashboardState {
  returningUser,
  firstTime,
  partialData,
  loading,
  offline,
  error,
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.state = HomeDashboardState.returningUser,
    this.tourTargets,
    this.notificationFocus,
    this.affirmationController,
  });
  final FeatureTourTargets? tourTargets;
  final String? notificationFocus;
  final AffirmationController? affirmationController;

  final HomeDashboardState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _entranceController;
  final _reminderTarget = GlobalKey();
  bool _reminderFocused = false;

  void _focusReminder() {
    if (_reminderFocused || widget.notificationFocus == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _reminderTarget.currentContext;
      if (!mounted || target == null) return;
      _reminderFocused = true;
      Scrollable.ensureVisible(
        target,
        alignment: 0.15,
        duration: Duration.zero,
      );
    });
  }

  final MoodRepository _moodRepo = MoodRepository();
  final HomeRepository _homeRepo = HomeRepository();
  late final Stream<List<MoodEntry>> _moodStream;
  bool _announcing = false;

  /// One piece of good news per visit: a rest day used or earned, or a trophy.
  Future<void> _announceRestDay() async {
    final progress = _streakController.progress;
    if (_announcing || progress == null || _streakController.loading) return;
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _announcing = true;
    try {
      final date = await unseenRestDay(progress);
      if (!mounted) return;
      if (date != null) {
        await showStreakSafe(
          context,
          date: date,
          checkedToday: progress.completedDates.contains(progress.localDate),
          onCheckIn: () => context.push(AppRouter.moodFeeling),
        );
        return;
      }
      // The first-run tour comes before any celebration.
      final local = LocalDbService();
      final settings = await local.settingsBox();
      if (settings.get('has_seen_tour') != true) return;
      final earned = await unseenEarnedRestDay(progress);
      if (!mounted) return;
      if (earned) {
        await showRestDayEarned(
          context,
          onSeeStreak: () => _openPage(
            StreakDetailScreen(
              streak: progress.currentDays,
              controller: _streakController,
            ),
          ),
        );
        return;
      }
      final wellness = WellnessProgress(
        moods: _moodRepo.currentEntries(),
        journals: JournalRepository().currentEntries(),
        now: DateTime.now(),
        calendarTime: local.accountTime,
      );
      final trophy = await unseenTrophy(
        wellness.derivedAwards,
        today: wellness.today,
        owner: local.activeUserId ?? 'device',
      );
      if (!mounted || trophy == null) return;
      await showNewTrophy(
        context,
        trophy: trophy,
        earned: WellnessMilestone.catalog
            .where((m) => wellness.derivedAwards[m.id] != null)
            .length,
        onSeeTrophies: () => _openPage(const AchievementsScreen()),
      );
    } catch (error) {
      // Good news is never worth breaking Home over.
      debugPrint('Home announcement skipped: ${error.runtimeType}');
    } finally {
      _announcing = false;
    }
  }

  void _openPage(Widget page) => unawaited(
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
  );

  DashboardData? _dashboard;
  bool _loadingDashboard = true;
  bool _refreshingDashboard = false;
  bool _dashboardRefreshFailed = false;
  late final StreakController _streakController;
  StreamSubscription<void>? _accountSubscription;
  int _dashboardRevision = 0;
  @override
  void initState() {
    super.initState();
    _moodStream = _moodRepo.watchMoodEntries();
    _streakController = StreakController()
      ..addListener(_streakChanged)
      ..addListener(_announceRestDay);
    // Started after the field is set: it notifies straight away.
    _streakController.start();
    WidgetsBinding.instance.addObserver(this);
    _accountSubscription = LocalDbService().accountChanges.listen((_) {
      if (!mounted) return;
      _dashboardRevision++;
      setState(() {
        _dashboard = null;
        _loadingDashboard = false;
        _refreshingDashboard = false;
        _dashboardRefreshFailed = false;
      });
      unawaited(_loadDashboard());
    });
    _loadDashboard();
    _entranceController = AnimationController(
      vsync: this,
      duration: const WellnessTokens().transition,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!shouldReduceMotion(context)) {
        _entranceController.forward();
      } else {
        _entranceController.value = 1;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _accountSubscription?.cancel();
    _streakController.removeListener(_streakChanged);
    _streakController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    StartupCover.retryWith(context, () => _loadDashboard());
    // Runs again when a pushed page closes and Home is back in front.
    if (ModalRoute.of(context)?.isCurrent == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _announceRestDay());
    }
  }

  void _streakChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_streakController.refresh());
    }
  }

  Future<void> _loadDashboard() async {
    if (_refreshingDashboard) return;
    final revision = ++_dashboardRevision;
    setState(() => _refreshingDashboard = true);
    try {
      if (DemoMode.instance.enabled) {
        StartupCover.ready(context);
        return;
      }
      final cached = await _homeRepo.getCachedDashboard();
      final offline =
          cached ?? await _homeRepo.getCachedDashboard(allowStale: true);
      if (!mounted || revision != _dashboardRevision) return;
      setState(() {
        _dashboard = offline ?? _dashboard;
        _loadingDashboard = false;
      });
      StartupCover.retryWith(context, _loadDashboard);
      StartupCover.ready(context);
      final hasToken = await AuthTokenService.hasToken();
      if (!mounted || revision != _dashboardRevision || !hasToken) return;

      final fresh = await _homeRepo.fetchDashboard();
      if (mounted && revision == _dashboardRevision) {
        setState(() {
          _dashboard = fresh;
          _dashboardRefreshFailed = false;
        });
      }
    } catch (_) {
      if (mounted && revision == _dashboardRevision && _dashboard == null) {
        setState(() => _dashboardRefreshFailed = true);
      }
    } finally {
      if (mounted && revision == _dashboardRevision) {
        setState(() {
          _loadingDashboard = false;
          _refreshingDashboard = false;
        });
      }
    }
  }

  int _localStreak(List<MoodEntry> entries) => WellnessProgress(
    moods: entries,
    journals: const [],
    now: DateTime.now(),
    calendarTime: LocalDbService().accountTime,
  ).current;

  @override
  Widget build(BuildContext context) {
    _focusReminder();
    if (widget.state == HomeDashboardState.error) {
      return _HomeErrorView(onRetry: () {});
    }

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: Theme.of(context).colorScheme.onSurface,
          displayColor: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      child: Scaffold(
        backgroundColor: context.cozyColors.wellness.canvas(
          Theme.of(context).brightness,
          MediaQuery.highContrastOf(context),
        ),
        body: SafeArea(
          bottom: !WellnessFloatingNavigation.overlapsContent(context),
          child: StreamBuilder<List<MoodEntry>>(
            key: ValueKey(LocalDbService().activeUserId),
            stream: _moodStream,
            initialData: _moodRepo.currentEntries(),
            builder: (context, snapshot) {
              if ((_loadingDashboard &&
                      _dashboard == null &&
                      (snapshot.data?.isEmpty ?? true)) ||
                  snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                return const _HomeSkeleton();
              }

              final entries = snapshot.data ?? [];
              final isEmpty =
                  entries.isEmpty &&
                  (_dashboard?.recentEntries.isEmpty ?? true) &&
                  _dashboard?.todayMood == null;
              // Compute streak
              final now = DateTime.now();
              final progress = _streakController.progress;
              final streak =
                  progress?.currentDays ??
                  _dashboard?.streakDays ??
                  _localStreak(entries);

              // Up to three recent entries
              final recentEntries =
                  _dashboard?.recentMoods(entries) ?? entries.take(3).toList();
              final today = LocalDbService().accountTime(now);
              final hasMoodToday =
                  progress?.todayCompleted ??
                  entries.any((entry) {
                    final day = LocalDbService().accountTime(entry.createdAt);
                    return day.year == today.year &&
                        day.month == today.month &&
                        day.day == today.day;
                  });

              return FadeIn(
                child: FeatureTour(
                  targets: widget.tourTargets,
                  child: _DashboardScope(
                    data: _dashboard,
                    child: Semantics(
                      label:
                          'Home dashboard loaded. $streak day streak. ${recentEntries.length} recent entries.',
                      child: RefreshIndicator.adaptive(
                        onRefresh: () async {
                          if (!DemoMode.instance.enabled) {
                            await UserDataFetcher().fetchAll();
                          }
                          await _loadDashboard();
                          await _streakController.refresh();
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            context.cozyColors.wellness.page,
                            context.cozyColors.wellness.page,
                            context.cozyColors.wellness.page,
                            wellnessFloatingClearance(context),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SyncQueueBadge(),
                              const BackgroundRestoreBadge(),
                              _AnimatedIn(
                                controller: _entranceController,
                                interval: const Interval(
                                  0,
                                  .35,
                                  curve: Curves.easeOutCubic,
                                ),
                                child: const _Header(),
                              ),
                              SizedBox(height: context.cozyColors.wellness.gap),
                              if (_dashboardRefreshFailed) ...[
                                WellnessPanel(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Semantics(
                                        liveRegion: true,
                                        child: Text(
                                          "Couldn't refresh Home. Your saved moods are still available.",
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyLarge,
                                        ),
                                      ),
                                      SizedBox(
                                        height:
                                            context.cozyColors.wellness.small,
                                      ),
                                      AppButton(
                                        text: 'Try again',
                                        role: AppButtonRole.tertiary,
                                        isLoading: _refreshingDashboard,
                                        loadingText: 'Refreshing Home…',
                                        onPressed: _loadDashboard,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: context.cozyColors.wellness.gap,
                                ),
                              ],
                              _HomeDesignCards(
                                moodSelector: _HomeEmotionStrip(
                                  key: widget.tourTargets?.hero,
                                ),
                                reminderKey: _reminderTarget,
                                notificationFocus: widget.notificationFocus,
                                entries: entries,
                                streak: streak,
                                streakController: _streakController,
                                isEmpty: isEmpty,
                                hasMoodToday: hasMoodToday,
                                affirmation: AffirmationPanel(
                                  compact: true,
                                  controller: widget.affirmationController,
                                ),
                              ),
                              const _GuestBanner(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DashboardScope extends InheritedWidget {
  const _DashboardScope({required this.data, required super.child});
  final DashboardData? data;
  static DashboardData? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DashboardScope>()?.data;
  @override
  bool updateShouldNotify(_DashboardScope oldWidget) => data != oldWidget.data;
}

class _GuestBanner extends StatelessWidget {
  const _GuestBanner();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: GuestSessionService().isGuestSession(),
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();

        final w = context.cozyColors.wellness;
        return Padding(
          padding: EdgeInsets.only(bottom: w.small),
          child: Wrap(
            spacing: w.contentGap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Guest mode', style: Theme.of(context).textTheme.bodyMedium),
              TextButton(
                onPressed: () => context.go(AppRouter.createAccount),
                child: const Text('Create account'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeEmotionStrip extends StatelessWidget {
  const _HomeEmotionStrip({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.cozyColors.wellness;
    return HomeDesignCard(
      color: t.accentPanel(Theme.of(context).colorScheme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'A MOMENT TO CHECK IN',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: t.tabCaption,
              letterSpacing: .91,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: t.contentGap),
          Text(
            'How are you feeling today?',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontSize: t.heading,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: t.small),
          const Text('Every feeling has a place here.'),
          SizedBox(height: t.gap),
          const MoodChipsRow(),
          SizedBox(height: t.gap),
          Text(
            'One small check-in. A little more clarity.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: t.tabCaption),
          ),
        ],
      ),
    );
  }
}

class _HomeDesignCards extends StatelessWidget {
  const _HomeDesignCards({
    this.reminderKey,
    this.notificationFocus,
    required this.entries,
    required this.streak,
    required this.streakController,
    required this.isEmpty,
    required this.hasMoodToday,
    required this.affirmation,
    required this.moodSelector,
  });
  final List<MoodEntry> entries;
  final int streak;
  final StreakController streakController;
  final bool isEmpty, hasMoodToday;
  final Widget affirmation, moodSelector;
  final GlobalKey? reminderKey;
  final String? notificationFocus;

  /// Beside the side bar, the gap between the columns sits on the fold.
  Widget _columns(
    BuildContext context, {
    required double horizontalInset,
    required double compactSpacing,
    required double columnSpacing,
    required Widget leading,
    required Widget trailing,
  }) {
    final size = MediaQuery.sizeOf(context);
    if (!CozySideRail.of(context) ||
        size.width <= size.height ||
        CozyDuoLayout.separatingFold(context) != null ||
        MediaQuery.textScalerOf(context).scale(16) > 22) {
      return CozyAdaptiveColumns(
        horizontalInset: horizontalInset,
        compactSpacing: compactSpacing,
        columnSpacing: columnSpacing,
        leading: leading,
        trailing: trailing,
      );
    }
    final left =
        size.width / 2 -
        MediaQuery.paddingOf(context).left -
        horizontalInset -
        columnSpacing / 2;
    return Row(
      textDirection: TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: columnSpacing,
      children: [
        SizedBox(width: left, child: leading),
        Expanded(child: trailing),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cozyColors.wellness;
    Widget title(String label) => Padding(
      padding: EdgeInsets.only(bottom: t.small),
      child: Text(label, style: t.sectionStyle(context)),
    );
    final screen = MediaQuery.sizeOf(context);
    final upright =
        screen.shortestSide >= 600 &&
        // An unfolded foldable is nearly square, so it reads like upright.
        screen.height > screen.width * .9 &&
        CozyDuoLayout.separatingFold(context) == null &&
        MediaQuery.textScalerOf(context).scale(16) <= 22;
    final today = KeyedSubtree(
      key: notificationFocus == 'affirmation' ? reminderKey : null,
      child: affirmation,
    );
    final rhythm = <Widget>[
      title('Your check-in rhythm'),
      HomeRhythmCard(
        key: notificationFocus == 'streak' ? reminderKey : null,
        entries: entries,
        streak: streak,
        hasMoodToday: hasMoodToday,
        progress: streakController.progress,
        onStreak: isEmpty
            ? () => context.push(AppRouter.moodFeeling)
            : () => _pushPage(
                context,
                StreakDetailScreen(
                  streak: streak,
                  controller: streakController,
                ),
              ),
      ),
      SizedBox(height: t.sectionSpacing),
      title('A little more you-time'),
      const HomeFeatureCards(),
      SizedBox(height: t.gap),
      Text(
        'Small steps. Your pace. Your cozy space.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ];
    return CozyContentWidth(
      maxWidth: 1120,
      // An upright tablet reads top to bottom, with two short cards paired.
      child: upright
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                moodSelector,
                SizedBox(height: t.gap),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: t.gap,
                  children: [
                    Expanded(child: today),
                    const Expanded(child: PreferenceSuggestions()),
                  ],
                ),
                SizedBox(height: t.sectionSpacing),
                ...rhythm,
              ],
            )
          : _columns(
              context,
              horizontalInset: t.page,
              compactSpacing: t.sectionSpacing,
              columnSpacing: t.sectionSpacing,
              leading: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  moodSelector,
                  SizedBox(height: t.gap),
                  today,
                  SizedBox(height: t.sectionSpacing),
                  const PreferenceSuggestions(),
                ],
              ),
              trailing: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rhythm,
              ),
            ),
    );
  }
}

/// Settings and notifications: beside the greeting, or atop the side bar.
class HomeHeaderActions extends StatelessWidget {
  const HomeHeaderActions({super.key, this.axis = Axis.horizontal});

  final Axis axis;

  @override
  Widget build(BuildContext context) => Flex(
    direction: axis,
    mainAxisSize: MainAxisSize.min,
    spacing: context.cozyColors.wellness.tight,
    children: [
      IconButton(
        key: const ValueKey('home-settings'),
        tooltip: 'Settings',
        onPressed: () => context.push(AppRouter.settings),
        icon: const Icon(Icons.settings_outlined),
        style: IconButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.surface,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      const NotificationBell(),
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfile?>(
      stream: ProfileRepository().watchProfile(),
      initialData: LocalDbService.instance.getUserProfile(),
      builder: (context, snapshot) {
        final profile = snapshot.data;
        final profileName = profile?.name.trim();
        final name = profileName == null || profileName.isEmpty
            ? 'Guest'
            : profileName;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppPressable(
              label: 'Open settings',
              onPressed: () => context.push(AppRouter.settings),
              child: Center(
                child: ProfileAvatar(
                  profile: profile,
                  size: context.cozyColors.wellness.profileSize,
                ),
              ),
            ),
            SizedBox(width: context.cozyColors.wellness.small),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back',
                    style: AppTextStyles.body1.copyWith(
                      fontSize: context.cozyColors.wellness.tabCaption,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.textMutedDark
                          : AppColors.textMutedLight,
                    ),
                  ),
                  if (name.isNotEmpty) SizedBox(height: 4),
                  if (name.isNotEmpty)
                    Text(
                      name,
                      style: AppTextStyles.heading2.copyWith(
                        fontSize: context.cozyColors.wellness.greetingSize,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            if (!CozySideRail.of(context)) const HomeHeaderActions(),
          ],
        );
      },
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(pageGutter, 16, pageGutter, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SkeletonLine(width: 130),
          SizedBox(height: 8),
          Row(
            children: const [
              _SkeletonLine(width: 110, height: 24),
              Spacer(),
              _SkeletonCircle(size: 40),
            ],
          ),
          SizedBox(height: 24),
          const _SkeletonBox(height: 140, radius: 20),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _SkeletonBox(height: 96, radius: 16)),
              SizedBox(width: 12),
              Expanded(child: _SkeletonBox(height: 96, radius: 16)),
            ],
          ),
          SizedBox(height: 32),
          const _SkeletonLine(width: 100),
          SizedBox(height: 12),
          const _SkeletonBox(height: 120, radius: 16),
          SizedBox(height: 32),
          const _SkeletonLine(width: 130),
          SizedBox(height: 12),
          const _SkeletonBox(height: 72, radius: 16),
          SizedBox(height: 8),
          const _SkeletonBox(height: 72, radius: 16),
        ],
      ),
    );
  }
}

class _HomeErrorView extends StatelessWidget {
  const _HomeErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    border: AppSurface.border(context),
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 44,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textMutedDark
                        : AppColors.textMutedLight,
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  "We couldn't load\nyour home screen.",
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading1.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Check your connection\nand try again.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textMutedDark
                        : AppColors.textMutedLight,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onRetry,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text('Try again'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StreakDetailScreen extends StatefulWidget {
  const StreakDetailScreen({
    super.key,
    required this.streak,
    this.repository,
    this.controller,
  });
  final int streak;
  final HomeRepository? repository;
  final StreakController? controller;
  @override
  State<StreakDetailScreen> createState() => _StreakDetailScreenState();
}

class _StreakDetailScreenState extends State<StreakDetailScreen>
    with WidgetsBindingObserver {
  late final StreakController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ??
        StreakController(repository: StreakRepository(api: widget.repository));
    _controller.start();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_controller.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cozyColors.wellness;
    return _DetailScaffold(
      title: 'Your streak',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _controller.progress;
          if (_controller.loading && progress == null) {
            return const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading your streak',
              ),
            );
          }
          if (progress == null) {
            return Column(
              children: [
                const Text(
                  'We could not check your streak. Your saved mood check-ins are safe. Connect to the internet and try again.',
                ),
                const SizedBox(height: 12),
                WellnessAction(
                  label: 'Try again',
                  onPressed: _controller.refresh,
                ),
              ],
            );
          }
          final count = progress.currentDays;
          final orange = Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFFFF9A5C)
              : const Color(0xFFC2410C);
          final checkedToday = progress.completedDates.contains(
            progress.localDate,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$count',
                            key: const ValueKey('streak-count'),
                            style: Theme.of(context).textTheme.displayMedium
                                ?.copyWith(
                                  fontSize: 64,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  color: orange,
                                ),
                          ),
                          Text(
                            'day streak',
                            style: Theme.of(
                              context,
                            ).textTheme.titleLarge?.copyWith(color: orange),
                          ),
                          Text(
                            checkedToday
                                ? 'You checked in today'
                                : 'Check in when you’re ready',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  StreakFire(
                    key: ValueKey('streak-fire-$count'),
                    size: 112,
                    lit: count > 0,
                  ),
                ],
              ),
              SizedBox(height: t.gap),
              if (_controller.offline ||
                  progress.estimated ||
                  progress.clockChanged) ...[
                Text(
                  progress.clockChanged
                      ? 'Your device time changed. Check your date and time settings. Showing the last confirmed streak.'
                      : progress.estimated
                      ? 'Progress shown is an estimate from this device. Your rest days and check-ins will be confirmed after sync.'
                      : 'Showing your saved streak. Connect to refresh.',
                ),
                SizedBox(height: t.small),
                WellnessAction(
                  label: 'Refresh streak',
                  onPressed: _controller.loading ? null : _controller.refresh,
                ),
                SizedBox(height: t.gap),
              ],
              StreakCalendar(progress: progress),
              SizedBox(height: t.gap),
              RestDaysCard(progress: progress),
              SizedBox(height: t.gap),
              NextTrophyCard(days: count),
              SizedBox(height: t.gap),
              if (checkedToday)
                WellnessAction(
                  label: 'Continue',
                  filled: true,
                  onPressed: () => Navigator.of(context).pop(),
                )
              else
                WellnessAction(
                  label: 'Check in today',
                  filled: true,
                  onPressed: () => context.push(AppRouter.moodFeeling),
                ),
              SizedBox(height: t.small),
              WellnessAction(
                label: 'View achievements',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AchievementsScreen(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      title: 'Insights',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  'This week',
                  style: AppTextStyles.heading1.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'You felt calmer\nthan last week.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textMutedDark
                        : AppColors.textMutedLight,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24),
          _WarmCard(
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mood trend',
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 16),
                const _SimpleAreaChart(),
              ],
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _BreakdownCard(
                  title: 'Most common',
                  value: 'Good',
                  mood: 'good',
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _BreakdownCard(
                  title: 'Most common trigger',
                  value: 'Work',
                ),
              ),
            ],
          ),
          SizedBox(height: 24),
          Text(
            'What helped',
            style: AppTextStyles.heading2.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '• Breathing (4 times)\n• Journaling (2 times)',
            style: AppTextStyles.body1.copyWith(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.textMutedDark
                  : AppColors.textMutedLight,
              height: 1.5,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Gentle note',
            style: AppTextStyles.heading2.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "You logged 12 entries this week. That's a lot of self-awareness.",
            style: AppTextStyles.body1.copyWith(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.textMutedDark
                  : AppColors.textMutedLight,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailScaffold extends StatelessWidget {
  const _DetailScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(pageGutter, 12, pageGutter, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.title, required this.value, this.mood});

  final String title;
  final String value;
  final String? mood;

  @override
  Widget build(BuildContext context) {
    return _WarmCard(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.body2.copyWith(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.textMutedDark
                  : AppColors.textMutedLight,
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              if (mood != null && MoodArtwork.assetFor(mood!) != null) ...[
                MoodArtwork(mood: mood!, size: 24),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  value,
                  style: AppTextStyles.heading2.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimpleAreaChart extends StatelessWidget {
  const _SimpleAreaChart();

  @override
  Widget build(BuildContext context) {
    const values = [28.0, 50.0, 68.0, 86.0, 70.0, 52.0, 38.0];
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values
            .map(
              (value) => Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: value,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .2 + value / 200),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _WarmCard extends StatelessWidget {
  const _WarmCard({required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor =
        color ?? Theme.of(context).colorScheme.surfaceContainer;
    final effectiveBorder = (isDark
        ? AppColors.borderDark.withValues(alpha: .9)
        : Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .65));

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: effectiveBorder),
      ),
      child: child,
    );
  }
}

class _AnimatedIn extends StatelessWidget {
  const _AnimatedIn({
    required this.controller,
    required this.child,
    required this.interval,
  });

  final AnimationController controller;
  final Widget child;
  final Interval interval;

  @override
  Widget build(BuildContext context) {
    if (shouldReduceMotion(context)) return child;

    final animation = CurvedAnimation(parent: controller, curve: interval);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - animation.value)),
            child: child,
          ),
        );
      },
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height, required this.radius});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SkeletonLoader(height: height, radius: radius);
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width, this.height = 16});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SkeletonLoader(width: width, height: height, radius: 20);
  }
}

class _SkeletonCircle extends StatelessWidget {
  const _SkeletonCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SkeletonLoader(width: size, height: size, radius: size / 2);
  }
}

void _pushPage(BuildContext context, Widget page) {
  final dashboard = _DashboardScope.of(context);
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => _DashboardScope(data: dashboard, child: page),
    ),
  );
}

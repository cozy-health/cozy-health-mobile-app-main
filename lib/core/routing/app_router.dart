import 'package:cozy_health/core/config/subscription_config.dart';
import '../services/personalization_service.dart';
import '../../features/crisis/data/next_of_kin_repository.dart';
import '../../features/crisis/presentation/widgets/next_of_kin_panel.dart';
import '../services/local_db_service.dart';
import '../../features/settings/presentation/screens/digital_wellbeing_screen.dart';
import '../../features/wellness/presentation/wellness_screen.dart';
import '../security_gate.dart';
import 'package:flutter/material.dart';
import '../widgets/plan_feature_gate.dart';
import '../models/app_notification.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/features/activity/presentation/screens/activity_screens.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_detail_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_shared_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_result_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_selection_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_taking_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_history_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_result_detail_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/content_home_screen.dart';
import '../../features/content/presentation/screens/published_article_browser.dart';
import '../data/demo_mode.dart';
import 'package:cozy_health/features/content/presentation/screens/category_detail_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/article_detail_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/saved_articles_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/content_search_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/daily_affirmation_screen.dart';

import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_moderation_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/create_post_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/post_detail_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/user_profile_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/follow_list_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_guidelines_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/moderation_queue_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/direct_messages_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/message_requests_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_search_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/featured_posts_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/topics_screen.dart';

import 'package:go_router/go_router.dart';
import '../../features/settings/presentation/screens/account_deletion_screen.dart';

import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/auth/presentation/screens/create_account_screen.dart';
import '../../features/auth/presentation/screens/congratulations_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/personalization/presentation/screens/personalization_screen.dart';
import '../../features/crisis/presentation/screens/crisis_screens.dart';

import '../../features/home/presentation/screens/main_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/notifications/presentation/screens/notification_detail_screen.dart';

import '../../features/insights/presentation/screens/mood_trend_screen.dart';
import '../../features/insights/presentation/screens/triggers_analysis_screen.dart';
import '../../features/insights/presentation/screens/sleep_mood_screen.dart';
import '../../features/insights/presentation/screens/activity_mood_screen.dart';
import '../../features/insights/presentation/screens/monthly_report_screen.dart';

import '../../features/mood_check_in/presentation/screens/mood_feeling_screen.dart';
import '../../features/journal/presentation/screens/journal_screen.dart';
import '../../features/journal/presentation/screens/voice_recording_screen.dart';
import '../../features/settings/presentation/screens/provider_hub_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/edit_profile_screen.dart';
import '../../features/settings/presentation/screens/privacy_settings_screen.dart';
import '../../features/settings/presentation/screens/help_support_screen.dart';
import '../../features/settings/presentation/screens/terms_policies_screen.dart';
import '../../features/settings/presentation/screens/report_problem_screen.dart';

import '../../features/settings/presentation/screens/provider_access_log_screen.dart';
import '../../features/settings/presentation/screens/subscription_screen.dart';
import '../../features/settings/presentation/screens/profile_view_screen.dart';
import '../../features/settings/presentation/screens/notification_preferences_screen.dart';
import '../../features/settings/presentation/screens/data_export_screen.dart';
import '../../features/settings/presentation/screens/change_password_screen.dart';
import '../../features/settings/presentation/screens/active_sessions_screen.dart';
import '../../features/settings/presentation/screens/appearance_settings_screen.dart';
import '../../features/settings/presentation/screens/language_settings_screen.dart';
import '../../features/settings/presentation/screens/accessibility_settings_screen.dart';
import '../../features/settings/presentation/screens/email_settings_screen.dart';
import '../../features/settings/presentation/screens/two_factor_auth_screen.dart';
import '../../features/settings/presentation/screens/connected_apps_screen.dart';
import '../../features/settings/presentation/screens/billing_history_screen.dart';
import '../../features/settings/presentation/screens/cancel_subscription_screen.dart';
import '../../features/settings/presentation/screens/restore_purchases_screen.dart';
import '../../features/settings/presentation/screens/referral_screen.dart';
import '../../features/settings/presentation/screens/feedback_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/legal_hub_screen.dart';
import '../../features/settings/presentation/screens/reminder_times_screen.dart';
import '../../features/settings/presentation/screens/blocked_users_screen.dart';
import '../../features/settings/presentation/screens/customer_operations_screens.dart';

class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String restore = '/restore';
  static const String createAccount = '/create-account';
  static const String forgotPassword = '/forgot-password';
  static const String congratulations = '/congratulations';
  static const String personalization = '/personalization';
  static const String preparingCozy = '/preparing-cozy';
  static const String settings = '/settings';
  static const String ageAuthorization = '/age-and-guardian';
  static const String editProfile = '/edit-profile';
  static const String privacySettings = '/privacy-settings';
  static const String helpSupport = '/help-support';
  static const String supportInbox = '/support-inbox';
  static const String privacyRequests = '/privacy-requests';
  static const String digitalWellbeing = '/digital-wellbeing';
  static const String termsPolicies = '/terms-policies';
  static const String reportProblem = '/report-problem';
  static const String provider = '/settings/provider';
  static const String providerAccessLog =
      '/settings/privacy/provider-access-log';

  /// Plan screens are unreachable while the app is free.
  static String? _plansOff(BuildContext context, GoRouterState state) =>
      SubscriptionConfig.enabled ? null : settings;

  static const String subscription = '/subscription';
  static const String profileView = '/profile-view';
  static const String notificationPreferences = '/notification-preferences';
  static const String dataExport = '/data-export';
  static const String accountDeletion = '/account-deletion';
  static const String changePassword = '/change-password';
  static const String activeSessions = '/active-sessions';
  static const String appearanceSettings = '/appearance-settings';
  static const String languageSettings = '/language-settings';
  static const String accessibilitySettings = '/accessibility-settings';
  static const String emailSettings = '/email-settings';
  static const String signInProtection = '/sign-in-protection';
  static const String twoFactorAuth = '/two-factor-auth';
  static const String connectedApps = '/connected-apps';
  static const String billingHistory = '/billing-history';
  static const String cancelSubscription = '/cancel-subscription';
  static const String restorePurchases = '/restore-purchases';
  static const String referral = '/referral';
  static const String feedback = '/feedback';
  static const String about = '/about';
  static const String legalHub = '/legal-hub';
  static const String legalTerms = '/legal/terms';
  static const String legalPrivacy = '/legal/privacy';
  static const String reminderTimes = '/reminder-times';
  static const String blockedUsers = '/blocked-users';
  static const String dataExportStatus = '/data-export-status';
  static const String downloadMyData = '/download-my-data';

  static const String home = '/home';

  static const String notifications = '/notifications';
  static const String notificationDetail = '/notification-detail';

  static const String insights = '/insights';
  static const String insightsMoodTrend = '/insights/mood-trend';
  static const String insightsTriggers = '/insights/triggers';
  static const String insightsSleepMood = '/insights/sleep-mood';
  static const String insightsActivityMood = '/insights/activity-mood';
  static const String insightsMonthlyReport = '/insights/monthly-report';

  static const String moodFeeling = '/mood-feeling';
  static const String moodSuccess = '/mood-success';
  static const String moodHistory = '/mood-history';
  static const String moodDetail = '/mood-detail';
  static const String quizSelection = '/quiz-selection';
  static const String quizTaking = '/quiz-taking';
  static const String journal = '/journal';
  static const String journalCompose = '/journal-compose';
  static const String voiceRecording = '/voice-recording';
  static const String activity = '/activity';
  static const String assistant = '/assistant';
  static const String quizDetail = '/quiz-detail';
  static const String quizResults = '/quiz-results';
  static const String quizHistory = '/quiz-history';
  static const String quizResultDetail = '/quiz-result-detail';

  static const String contentHome = '/content';
  static const String categoryDetail = '/category-detail';
  static const String articleDetail = '/article-detail';
  static const String savedArticles = '/saved-articles';
  static const String contentSearch = '/content-search';
  static const String dailyAffirmation = '/daily-affirmation';

  static const String communityHub = '/community';
  static const String wellnessChallenges = '/wellness/challenges';
  static const String wellnessPackages = '/wellness/packages';
  static const String createPost = '/community/create-post';
  static const String postDetail = '/community/post-detail';
  static const String userProfile = '/community/user-profile';
  static const String followList = '/community/follow-list';
  static const String communityGuidelines = '/community/guidelines';
  static const String moderationQueue = '/community/moderation';
  static const String directMessages = '/community/dm';
  static const String messageRequests = '/community/dm-requests';
  static const String communitySearch = '/community/search';
  static const String featuredPosts = '/community/featured';
  static const String topics = '/community/topics';

  static const String crisisHub = '/crisis';
  static const String crisisOverlay = '/crisis-overlay';
  static const String crisisContact = '/crisis-contact';
  static const String nextOfKinSetup = '/next-of-kin-setup';
  static const String safetyPlan = '/safety-plan';
  static const String safetyPlanView = '/safety-plan-view';
  static const String grounding = '/grounding';
  static const String breathing = '/breathing';
  static const String professionalHelp = '/professional-help';
  static const String crisisFollowUp = '/crisis-follow-up';

  static Map<String, dynamic> _extraMap(GoRouterState state) {
    final extra = state.extra;
    if (extra is Map<String, dynamic>) return extra;
    return {};
  }

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: splash,
    routes: [
      GoRoute(
        path: splash,
        name: 'splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: onboarding,
        name: 'onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: welcome,
        name: 'welcome',
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: login,
        name: 'login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: forgotPassword,
        name: 'forgotPassword',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: createAccount,
        name: 'createAccount',
        builder: (_, __) => const CreateAccountScreen(),
      ),
      GoRoute(
        path: congratulations,
        name: 'congratulations',
        builder: (_, __) => const CongratulationsScreen(),
      ),
      GoRoute(
        path: personalization,
        name: 'personalization',
        redirect: (_, __) async {
          final owner = LocalDbService().activeUserId;
          if (owner == null) return welcome;
          try {
            return await PersonalizationService().hasCompletedPersonalization()
                ? home
                : null;
          } catch (_) {
            return null;
          }
        },
        builder: (_, __) => const PersonalizationScreen(),
      ),
      GoRoute(
        path: preparingCozy,
        name: 'preparingCozy',
        redirect: (_, __) => home,
      ),

      GoRoute(path: restore, name: 'restore', redirect: (_, __) => home),
      GoRoute(
        path: home,
        name: 'home',
        redirect: (_, __) async {
          try {
            if (await PersonalizationService().needsSetup()) {
              return personalization;
            }
            return await NextOfKinRepository().needsSetup()
                ? nextOfKinSetup
                : null;
          } catch (_) {
            return null;
          }
        },
        builder: (_, state) =>
            MainScreen(notificationFocus: state.uri.queryParameters['focus']),
      ),

      GoRoute(
        path: notifications,
        name: 'notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: notificationDetail,
        name: 'notificationDetail',
        builder: (_, state) => NotificationDetailScreen(
          notification: state.extra is AppNotification
              ? state.extra as AppNotification
              : null,
        ),
      ),
      GoRoute(
        path: insights,
        name: 'insights',
        builder: (_, __) => const PlanFeatureGate(
          feature: 'trends_dashboard',
          child: MoodTrendScreen(),
        ),
      ),
      GoRoute(
        path: insightsMoodTrend,
        name: 'insightsMoodTrend',
        builder: (_, __) => const PlanFeatureGate(
          feature: 'trends_dashboard',
          child: MoodTrendScreen(),
        ),
      ),
      GoRoute(
        path: insightsTriggers,
        name: 'insightsTriggers',
        builder: (_, __) => const PlanFeatureGate(
          feature: 'trends_dashboard',
          child: TriggersAnalysisScreen(),
        ),
      ),
      GoRoute(
        path: insightsSleepMood,
        name: 'insightsSleepMood',
        builder: (_, __) => const PlanFeatureGate(
          feature: 'trends_dashboard',
          child: SleepMoodScreen(),
        ),
      ),
      GoRoute(
        path: insightsActivityMood,
        name: 'insightsActivityMood',
        builder: (_, __) => const PlanFeatureGate(
          feature: 'trends_dashboard',
          child: ActivityMoodScreen(),
        ),
      ),
      GoRoute(
        path: insightsMonthlyReport,
        name: 'insightsMonthlyReport',
        builder: (_, __) => const PlanFeatureGate(
          feature: 'trends_dashboard',
          child: MonthlyReportScreen(),
        ),
      ),
      GoRoute(
        path: moodFeeling,
        name: 'moodFeeling',
        builder: (_, state) => MoodFeelingScreen(
          entry: state.extra is MoodEntry ? state.extra as MoodEntry : null,
          initialMood: state.uri.queryParameters['mood'],
        ),
      ),
      GoRoute(
        path: moodSuccess,
        name: 'moodSuccess',
        builder: (_, state) => MoodCheckInSuccessScreen(
          entry: state.extra is MoodEntry ? state.extra as MoodEntry : null,
        ),
      ),
      GoRoute(
        path: moodHistory,
        name: 'moodHistory',
        builder: (_, state) => MoodHistoryScreen(
          selectedDay: state.extra is DateTime ? state.extra as DateTime : null,
        ),
      ),
      GoRoute(
        path: moodDetail,
        name: 'moodDetail',
        builder: (_, state) => MoodDetailViewScreen(
          entry: state.extra is MoodEntry ? state.extra as MoodEntry : null,
        ),
      ),

      GoRoute(
        path: quizSelection,
        name: 'quizSelection',
        builder: (_, __) => const QuizSelectionScreen(),
      ),
      GoRoute(
        path: '/quiz-shared',
        builder: (_, __) => const QuizSharedScreen(),
      ),
      GoRoute(
        path: '/quiz-shared/:id',
        builder: (_, state) =>
            QuizSharedScreen(shareId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/quiz-invitation',
        builder: (_, __) => const QuizInvitationScreen(),
      ),
      GoRoute(
        path: '/quiz-username',
        builder: (_, __) => const QuizUsernameScreen(),
      ),
      GoRoute(
        path: '/quiz-attempt/:id',
        builder: (_, state) =>
            QuizResultDetailScreen(extra: {'id': state.pathParameters['id']}),
      ),
      GoRoute(
        path: quizResults,
        name: 'quizResults',
        builder: (_, state) => QuizResultScreen(extra: _extraMap(state)),
      ),
      GoRoute(
        path: quizHistory,
        name: 'quizHistory',
        builder: (_, __) => const QuizHistoryScreen(),
      ),
      GoRoute(
        path: quizResultDetail,
        name: 'quizResultDetail',
        builder: (_, state) => QuizResultDetailScreen(extra: _extraMap(state)),
      ),
      GoRoute(
        path: crisisHub,
        name: 'crisisHub',
        builder: (_, __) => const CrisisResourcesHubScreen(),
      ),
      GoRoute(
        path: crisisOverlay,
        name: 'crisisOverlay',
        builder: (_, __) => const CrisisDetectionOverlayScreen(),
      ),
      GoRoute(
        path: nextOfKinSetup,
        redirect: (_, __) {
          final owner = LocalDbService().activeUserId;
          return owner == null || owner.startsWith('guest_') ? home : null;
        },
        builder: (_, state) => PopScope(
          canPop: false,
          child: NextOfKinPanel(
            setup: true,
            afterMood: state.uri.queryParameters['afterMood'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: crisisContact,
        name: 'crisisContact',
        builder: (_, state) => state.uri.queryParameters['add'] == 'true'
            ? const NextOfKinPanel(startAdding: true)
            : const EmergencyContactScreen(),
      ),
      GoRoute(
        path: safetyPlan,
        name: 'safetyPlan',
        builder: (_, __) => const SafetyPlanScreen(),
      ),
      GoRoute(
        path: safetyPlanView,
        name: 'safetyPlanView',
        builder: (_, __) => const PersistedSafetyPlanViewScreen(),
      ),
      GoRoute(
        path: grounding,
        name: 'grounding',
        builder: (_, __) => const GroundingExerciseScreen(),
      ),
      GoRoute(
        path: breathing,
        name: 'breathing',
        builder: (_, __) => const BreathingExerciseScreen(),
      ),
      GoRoute(
        path: professionalHelp,
        name: 'professionalHelp',
        builder: (_, __) => const ProfessionalHelpScreen(),
      ),
      GoRoute(
        path: crisisFollowUp,
        name: 'crisisFollowUp',
        builder: (_, __) => const CrisisFollowUpScreen(),
      ),
      GoRoute(
        path: quizDetail,
        name: 'quizDetail',
        builder: (_, state) {
          return QuizDetailScreen(extra: _extraMap(state));
        },
      ),
      GoRoute(
        path: quizTaking,
        name: 'quizTaking',
        builder: (_, state) => PlanFeatureGate(
          feature: 'assessments',
          child: QuizTakingScreen(extra: _extraMap(state)),
        ),
      ),
      GoRoute(
        path: contentHome,
        name: 'contentHome',
        builder: (_, __) => DemoMode.instance.enabled
            ? const ContentHomeScreen()
            : const PublishedArticleBrowser(),
      ),
      GoRoute(
        path: categoryDetail,
        name: 'categoryDetail',
        builder: (_, state) => DemoMode.instance.enabled
            ? CategoryDetailScreen(extra: _extraMap(state))
            : PublishedArticleBrowser(
                category: _extraMap(state)['id']?.toString(),
              ),
      ),
      GoRoute(
        path: articleDetail,
        name: 'articleDetail',
        builder: (_, state) =>
            !DemoMode.instance.enabled &&
                _extraMap(state)['publishedArticle'] != true
            ? PublishedArticleLoader(extra: _extraMap(state))
            : ArticleDetailScreen(extra: _extraMap(state)),
      ),
      GoRoute(
        path: savedArticles,
        name: 'savedArticles',
        builder: (_, __) => const SavedArticlesScreen(),
      ),
      GoRoute(
        path: contentSearch,
        name: 'contentSearch',
        builder: (_, __) => DemoMode.instance.enabled
            ? const ContentSearchScreen()
            : const PublishedArticleBrowser(search: true),
      ),
      GoRoute(
        path: dailyAffirmation,
        name: 'dailyAffirmation',
        builder: (_, __) => const DailyAffirmationScreen(),
      ),
      GoRoute(
        path: communityHub,
        name: 'communityHub',
        builder: (_, state) => CommunityHubScreen(
          initialTopic: state.uri.queryParameters['topic'],
        ),
      ),
      GoRoute(
        path: '/community/moderation',
        builder: (_, __) => const CommunityModerationScreen(),
      ),
      GoRoute(
        path: wellnessChallenges,
        builder: (_, __) => const WellnessScreen(),
      ),
      GoRoute(
        path: wellnessPackages,
        redirect: _plansOff,
        builder: (_, __) => const SubscriptionScreen(
          title: 'Cozy Packages',
          deferBilling: true,
        ),
      ),
      GoRoute(
        path: createPost,
        name: 'createPost',
        builder: (_, state) => PlanFeatureGate(
          feature: 'community_participate',
          child: CreatePostScreen(
            draft: _extraMap(state)['draft'] as String?,
            topic: _extraMap(state)['topic'] as String?,
          ),
        ),
      ),
      GoRoute(
        path: postDetail,
        name: 'postDetail',
        builder: (_, state) => PostDetailScreen(
          post: _extraMap(state)['post'] as Map<String, dynamic>? ?? {},
        ),
      ),
      GoRoute(
        path: userProfile,
        name: 'userProfile',
        builder: (_, state) => UserProfileScreen(extra: _extraMap(state)),
      ),
      GoRoute(
        path: followList,
        name: 'followList',
        builder: (_, __) => const FollowListScreen(),
      ),
      GoRoute(
        path: communityGuidelines,
        name: 'communityGuidelines',
        builder: (_, __) => const CommunityGuidelinesScreen(),
      ),
      GoRoute(
        path: moderationQueue,
        name: 'moderationQueue',
        builder: (_, __) => const ModerationQueueScreen(),
      ),
      GoRoute(
        path: directMessages,
        name: 'directMessages',
        builder: (_, state) => DirectMessagesScreen(extra: _extraMap(state)),
      ),
      GoRoute(
        path: messageRequests,
        name: 'messageRequests',
        builder: (_, __) => const MessageRequestsScreen(),
      ),
      GoRoute(
        path: communitySearch,
        name: 'communitySearch',
        builder: (_, __) => const CommunitySearchScreen(),
      ),
      GoRoute(
        path: featuredPosts,
        name: 'featuredPosts',
        builder: (_, __) => const FeaturedPostsScreen(),
      ),
      GoRoute(
        path: topics,
        name: 'topics',
        builder: (_, __) => const TopicsScreen(),
      ),

      GoRoute(
        path: journal,
        name: 'journal',
        builder: (_, __) => const SecurityGate(
          journal: true,
          journalRoot: true,
          child: JournalScreen(),
        ),
      ),
      GoRoute(
        path: journalCompose,
        builder: (_, state) => SecurityGate(
          journal: true,
          journalRoot: true,
          child: JournalScreen(
            openCompose: true,
            initialPrompt: state.extra is JournalPrompt
                ? state.extra as JournalPrompt
                : null,
          ),
        ),
      ),
      GoRoute(
        path: voiceRecording,
        name: 'voiceRecording',
        builder: (_, __) => const SecurityGate(
          journal: true,
          journalRoot: true,
          child: VoiceRecordingScreen(),
        ),
      ),
      GoRoute(
        path: activity,
        name: 'activity',
        builder: (_, __) => const ActivityScreen(),
      ),
      GoRoute(
        path: assistant,
        name: 'assistant',
        redirect: (_, __) => provider,
      ),
      GoRoute(
        path: settings,
        name: 'settings',
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(path: ageAuthorization, redirect: (_, __) => settings),
      GoRoute(
        path: editProfile,
        name: 'editProfile',
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(
        path: privacySettings,
        name: 'privacySettings',
        builder: (_, __) => const PrivacySettingsScreen(),
      ),
      GoRoute(
        path: digitalWellbeing,
        name: 'digitalWellbeing',
        builder: (_, __) => const DigitalWellbeingScreen(),
      ),
      GoRoute(
        path: helpSupport,
        name: 'helpSupport',
        builder: (_, __) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: supportInbox,
        name: 'supportInbox',
        builder: (_, __) => const SupportInboxScreen(),
      ),
      GoRoute(
        path: privacyRequests,
        name: 'privacyRequests',
        builder: (_, __) => const PrivacyRequestsScreen(),
      ),
      GoRoute(
        path: termsPolicies,
        name: 'termsPolicies',
        builder: (_, __) => const TermsPoliciesScreen(),
      ),
      GoRoute(
        path: legalTerms,
        name: 'legalTerms',
        builder: (_, __) => const TermsPoliciesScreen(title: 'Terms'),
      ),
      GoRoute(
        path: legalPrivacy,
        name: 'legalPrivacy',
        builder: (_, __) => const TermsPoliciesScreen(title: 'Privacy Policy'),
      ),
      GoRoute(
        path: reportProblem,
        name: 'reportProblem',
        builder: (_, __) => const ReportProblemScreen(),
      ),
      GoRoute(
        path: provider,
        name: 'provider',
        builder: (_, __) => const ProviderHubScreen(),
      ),
      GoRoute(
        path: providerAccessLog,
        name: 'providerAccessLog',
        builder: (_, __) => const ProviderAccessLogScreen(),
      ),
      GoRoute(
        path: subscription,
        redirect: _plansOff,
        name: 'subscription',
        builder: (_, __) => const SubscriptionScreen(),
      ),
      GoRoute(
        path: profileView,
        name: 'profileView',
        builder: (_, __) => const ProfileViewScreen(),
      ),
      GoRoute(
        path: notificationPreferences,
        name: 'notificationPreferences',
        builder: (_, __) => const NotificationPreferencesScreen(),
      ),
      GoRoute(
        path: dataExport,
        name: 'dataExport',
        builder: (context, _) => PrivacyRequestsScreen(
          onDeviceExport: () => context.pushNamed('deviceDataExport'),
        ),
      ),
      GoRoute(
        path: '/device-data-export',
        name: 'deviceDataExport',
        builder: (_, __) => const DataExportScreen(),
      ),
      GoRoute(
        path: accountDeletion,
        name: 'accountDeletion',
        builder: (_, __) => const AccountDeletionScreen(),
      ),
      GoRoute(
        path: changePassword,
        name: 'changePassword',
        builder: (_, __) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: activeSessions,
        name: 'activeSessions',
        builder: (_, __) => const ActiveSessionsScreen(),
      ),
      GoRoute(
        path: appearanceSettings,
        name: 'appearanceSettings',
        builder: (_, __) => const AppearanceSettingsScreen(),
      ),
      GoRoute(
        path: languageSettings,
        name: 'languageSettings',
        builder: (_, __) => const LanguageSettingsScreen(),
      ),
      GoRoute(
        path: accessibilitySettings,
        name: 'accessibilitySettings',
        builder: (_, __) => const AccessibilitySettingsScreen(),
      ),
      GoRoute(
        path: emailSettings,
        name: 'emailSettings',
        builder: (_, __) => const EmailSettingsScreen(),
      ),
      GoRoute(
        path: signInProtection,
        name: 'signInProtection',
        builder: (_, __) => const TwoFactorAuthScreen(),
      ),
      GoRoute(path: twoFactorAuth, redirect: (_, __) => signInProtection),
      GoRoute(
        path: connectedApps,
        name: 'connectedApps',
        builder: (_, __) => const ConnectedAppsScreen(),
      ),
      GoRoute(
        path: billingHistory,
        redirect: _plansOff,
        name: 'billingHistory',
        builder: (_, __) => const BillingHistoryScreen(),
      ),
      GoRoute(
        path: cancelSubscription,
        redirect: _plansOff,
        name: 'cancelSubscription',
        builder: (_, __) => const CancelSubscriptionScreen(),
      ),
      GoRoute(
        path: restorePurchases,
        name: 'restorePurchases',
        builder: (_, __) => const RestorePurchasesScreen(),
      ),
      GoRoute(
        path: referral,
        name: 'referral',
        builder: (_, __) => const ReferralScreen(),
      ),
      GoRoute(
        path: feedback,
        name: 'feedback',
        builder: (_, __) => const FeedbackScreen(),
      ),
      GoRoute(
        path: about,
        name: 'about',
        builder: (_, __) => const AboutScreen(),
      ),
      GoRoute(
        path: legalHub,
        name: 'legalHub',
        builder: (_, __) => const LegalHubScreen(),
      ),
      GoRoute(
        path: reminderTimes,
        name: 'reminderTimes',
        builder: (_, __) => const ReminderTimesScreen(),
      ),
      GoRoute(
        path: blockedUsers,
        name: 'blockedUsers',
        builder: (_, __) => const BlockedUsersScreen(),
      ),
      GoRoute(
        path: dataExportStatus,
        name: 'dataExportStatus',
        redirect: (_, __) => dataExport,
      ),
      GoRoute(
        path: downloadMyData,
        name: 'downloadMyData',
        redirect: (_, __) => dataExport,
      ),
    ],
  );
}

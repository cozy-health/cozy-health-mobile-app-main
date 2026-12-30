import 'package:cozy_health/features/settings/presentation/widgets/plan_chooser.dart';
import 'package:cozy_health/features/settings/presentation/widgets/feature_paywall.dart';
// Draws screens to PNGs without a phone or emulator. Not part of the test run
// (no _test suffix). Run:
//   flutter test --dart-define=INTERNAL_TEST_BUILD=true --dart-define=COZY_ENVIRONMENT=development test/previews/phase5b.dart
// Output: build/mood-selection-review/p4-*.png
import 'dart:io';
import 'package:cozy_health/utils/screen_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cozy_health/core/data/demo_mode.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/models/journal_entry.dart';
import 'package:cozy_health/core/models/app_notification.dart';
import 'package:cozy_health/core/models/saved_article.dart';
import 'package:cozy_health/core/models/quiz_attempt.dart';
import 'package:cozy_health/core/models/chat_message.dart';
import 'package:cozy_health/core/models/chat_conversation.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import '../support/local_fonts.dart';
import '../support/mood_review_capture.dart';
import 'package:cozy_health/features/notifications/presentation/screens/notification_detail_screen.dart';
import 'package:cozy_health/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/about_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/accessibility_settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/account_deletion_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/active_sessions_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/appearance_settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/billing_history_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/blocked_users_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/cancel_subscription_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/change_password_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/connected_apps_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/customer_operations_screens.dart';
import 'package:cozy_health/features/settings/presentation/screens/data_export_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/data_export_status_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/digital_wellbeing_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/download_my_data_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/edit_profile_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/email_settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/feedback_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/help_center_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/help_support_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/language_settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/legal_hub_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/notification_preferences_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/privacy_settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/profile_view_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/referral_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/reminder_times_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/report_problem_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/restore_purchases_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/student_verification_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/subscription_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/terms_policies_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/two_factor_auth_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    );
    directory = await Directory.systemTemp.createTemp('cozy_ui_review_');
    Hive.init(directory.path);
    Hive.registerAdapter(UserProfileAdapter());
    Hive.registerAdapter(MoodEntryAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(AppNotificationAdapter());
    Hive.registerAdapter(SavedArticleAdapter());
    Hive.registerAdapter(QuizAttemptAdapter());
    Hive.registerAdapter(ChatMessageAdapter());
    Hive.registerAdapter(ChatConversationAdapter());
    await EncryptedHive.openBox<ChatMessage>(LocalDbService.chatMessageBoxName);
    await EncryptedHive.openBox<ChatConversation>(
      LocalDbService.chatConversationBoxName,
    );
    await EncryptedHive.openBox<UserProfile>(LocalDbService.userProfileBoxName);
    await EncryptedHive.openBox<MoodEntry>(LocalDbService.moodBoxName);
    await EncryptedHive.openBox<JournalEntry>(LocalDbService.journalBoxName);
    await EncryptedHive.openBox<AppNotification>(
      LocalDbService.appNotificationBoxName,
    );
    await EncryptedHive.openBox<SavedArticle>(
      LocalDbService.savedArticleBoxName,
    );
    await EncryptedHive.openBox<QuizAttempt>(LocalDbService.quizAttemptBoxName);
    await LocalDbService().settingsBox();
    await LocalDbService().preferencesBox();
  });
  setUp(() => DemoMode.instance.enabled = true);
  tearDown(() => DemoMode.instance.enabled = false);
  tearDownAll(() async {
    await Hive.close();
    Hive.resetAdapters();
    await directory.delete(recursive: true);
    resetLocalTestFonts();
  });

  Future<void> shot(
    WidgetTester tester,
    Widget screen,
    String name,
    bool dark, {
    Future<void> Function()? then,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox.shrink(),
          routes: [GoRoute(path: 'test', builder: (_, _) => screen)],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        builder: (context, child) {
          ScreenUtil.init(context);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: RepaintBoundary(
              key: const ValueKey('capture'),
              child: child!,
            ),
          );
        },
        routerConfig: router,
      ),
    );
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (then != null) await then();
    await captureMoodReview(tester, 'p6-$name-${dark ? 'dark' : 'light'}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  for (final dark in [false, true]) {
    final screens = <String, Widget Function()>{
      'About': () => AboutScreen(),
      'AccessibilitySettings': () => AccessibilitySettingsScreen(),
      'AccountDeletion': () => AccountDeletionScreen(),
      'Achievements': () => AchievementsScreen(),
      'ActiveSessions': () => ActiveSessionsScreen(),
      'AppearanceSettings': () => AppearanceSettingsScreen(),
      'BillingHistory': () => BillingHistoryScreen(),
      'BlockedUsers': () => BlockedUsersScreen(),
      'CancelSubscription': () => CancelSubscriptionScreen(),
      'ChangePassword': () => ChangePasswordScreen(),
      'ConnectedApps': () => ConnectedAppsScreen(),
      'SupportInbox': () => SupportInboxScreen(),
      'PrivacyRequests': () => PrivacyRequestsScreen(),
      'DataExport': () => DataExportScreen(),
      'DataExportStatus': () => DataExportStatusScreen(),
      'DigitalWellbeing': () => DigitalWellbeingScreen(),
      'DownloadMyData': () => DownloadMyDataScreen(),
      'EditProfile': () => EditProfileScreen(),
      'EmailSettings': () => EmailSettingsScreen(),
      'Feedback': () => FeedbackScreen(),
      'HelpCenter': () => HelpCenterScreen(),
      'HelpSupport': () => HelpSupportScreen(),
      'LanguageSettings': () => LanguageSettingsScreen(),
      'LegalHub': () => LegalHubScreen(),
      'NotificationPreferences': () => NotificationPreferencesScreen(),
      'PrivacySettings': () => PrivacySettingsScreen(),
      'ProfileView': () => ProfileViewScreen(),
      'Referral': () => ReferralScreen(),
      'ReminderTimes': () => ReminderTimesScreen(),
      'ReportProblem': () => ReportProblemScreen(),
      'RestorePurchases': () => RestorePurchasesScreen(),
      'Settings': () => SettingsScreen(),
      'StudentVerification': () => StudentVerificationScreen(),
      'Subscription': () => SubscriptionScreen(),
      'TermsPolicies': () => TermsPoliciesScreen(),
      'TwoFactorAuth': () => TwoFactorAuthScreen(),
      'Notifications': () => NotificationsScreen(),
      'NotificationDetail': () => NotificationDetailScreen(),
      for (final f in [
        'provider_chat',
        'trends_dashboard',
        'assessments',
        'challenges',
        'voice',
        'journal_share',
        'community_participate',
      ])
        'pay_$f': () => FeaturePaywall(
          feature: f,
          onUnlocked: () {},
          onClose: () {},
          offer: const PlanOffer(options: []),
        ),
    };
    for (final e in screens.entries) {
      testWidgets('${e.key} dark=$dark', (tester) async {
        await shot(tester, e.value(), e.key, dark);
      });
    }
  }
}

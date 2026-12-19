import 'package:cozy_health/core/widgets/app_button.dart';
import 'package:cozy_health/features/settings/presentation/screens/account_deletion_screen.dart';
import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cozy_health/core/widgets/empty_state.dart';
import 'package:cozy_health/core/data/demo_mode.dart';
import 'package:cozy_health/features/home/presentation/widgets/home_design_widgets.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/models/journal_entry.dart';
import 'package:cozy_health/core/models/app_notification.dart';
import 'package:cozy_health/core/models/saved_article.dart';
import 'package:cozy_health/core/models/quiz_attempt.dart';
import 'package:cozy_health/features/quiz/data/quiz_repository.dart';
import 'package:cozy_health/features/quiz/domain/clinical_assessment.dart';
import '../quiz/assessment_fixture.dart';

import 'package:cozy_health/core/models/safety_plan.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/features/home/presentation/screens/home_screen.dart';
import 'package:cozy_health/features/home/presentation/widgets/mood_chips_row.dart';
import 'package:cozy_health/features/mood_check_in/presentation/screens/mood_feeling_screen.dart';
import 'package:cozy_health/features/journal/presentation/screens/journal_screen.dart';
import 'package:cozy_health/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/insights_home_screen.dart';
import 'package:cozy_health/features/insights/presentation/widgets/insights_feed.dart';
import 'package:cozy_health/features/assistant/presentation/widgets/conversation_list_view.dart';
import 'package:cozy_health/features/assistant/models/chat.dart';
import 'package:cozy_health/features/crisis/presentation/screens/crisis_screens.dart';
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_search_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/content_home_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/category_detail_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/saved_articles_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_selection_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_history_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/blocked_users_screen.dart';

class _ApprovedQuizRepository extends QuizRepository {
  @override
  Future<List<ClinicalAssessment>> catalog() async => ClinicalAssessment.all
      .map((a) => ClinicalAssessment.fromDefinition(assessmentFixture(a)))
      .toList();
  @override
  Future<List<QuizAttempt>> fetchAttempts() async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  final local = LocalDbService();

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    directory = await Directory.systemTemp.createTemp('cozy_empty_states_');
    Hive.init(directory.path);
    Hive.registerAdapter(MoodEntryAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(AppNotificationAdapter());
    Hive.registerAdapter(SavedArticleAdapter());
    Hive.registerAdapter(QuizAttemptAdapter());
    Hive.registerAdapter(SafetyPlanAdapter());
    Hive.registerAdapter(UserProfileAdapter());
    await EncryptedHive.openBox<MoodEntry>(LocalDbService.moodBoxName);
    await EncryptedHive.openBox<JournalEntry>(LocalDbService.journalBoxName);
    await EncryptedHive.openBox<AppNotification>(
      LocalDbService.appNotificationBoxName,
    );
    await EncryptedHive.openBox<SavedArticle>(
      LocalDbService.savedArticleBoxName,
    );
    await EncryptedHive.openBox<QuizAttempt>(LocalDbService.quizAttemptBoxName);
    await EncryptedHive.openBox<SafetyPlan>(LocalDbService.safetyPlanBoxName);
    await EncryptedHive.openBox<UserProfile>(LocalDbService.userProfileBoxName);
  });
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await local.moodBox.clear();
    await local.journalBox.clear();
    await EncryptedHive.box<AppNotification>(
      LocalDbService.appNotificationBoxName,
    ).clear();
    await EncryptedHive.box<SavedArticle>(
      LocalDbService.savedArticleBoxName,
    ).clear();
    await EncryptedHive.box<QuizAttempt>(
      LocalDbService.quizAttemptBoxName,
    ).clear();
    await EncryptedHive.box<SafetyPlan>(
      LocalDbService.safetyPlanBoxName,
    ).clear();
  });
  tearDownAll(() async {
    await Hive.close();
    Hive.resetAdapters();
    await directory.delete(recursive: true);
  });

  Future<GoRouter> mount(WidgetTester tester, Widget screen) async {
    final router = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(path: '/test', builder: (_, _) => screen),
        for (final route in [
          AppRouter.moodFeeling,
          AppRouter.safetyPlan,
          AppRouter.contentHome,
          AppRouter.quizSelection,
          AppRouter.createPost,
          AppRouter.moodHistory,
          AppRouter.insights,
          AppRouter.provider,
        ])
          GoRoute(
            path: route,
            builder: (_, _) => Scaffold(body: Text('destination:$route')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    if (screen is HomeScreen) {
      // Home has an existing continuously pulsing hero when moods exist.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    } else {
      await tester.pumpAndSettle();
    }
    return router;
  }

  Future<void> tapCta(WidgetTester tester, String label, String route) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(find.text('destination:$route'), findsOneWidget);
  }

  testWidgets('Home first check-in and affirmation fallback', (tester) async {
    await mount(tester, const HomeScreen());
    expect(find.byType(MoodChipsRow), findsOneWidget);
    expect(find.text('Your first check-in starts here.'), findsNothing);
    expect(find.byType(HomeRhythmCard), findsOneWidget);
    expect(find.text('Your check-in rhythm'), findsOneWidget);
    expect(
      find.text('A small check-in can be a place to start.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Your journal'));
    expect(find.byType(HomeFeatureCards), findsOneWidget);
    await tapCta(tester, 'Happy', AppRouter.moodFeeling);
  });

  testWidgets(
    'Home partial data confirms the check-in and keeps insights reachable',
    (tester) async {
      final now = DateTime.now();
      await tester.runAsync(
        () => local.saveMoodEntry(
          MoodEntry(
            id: 'one',
            mood: 'calm',
            intensity: 5,
            createdAt: now,
            updatedAt: now,
          ),
        ),
      );
      await mount(tester, const HomeScreen());
      expect(find.text('Your first check-in starts here.'), findsNothing);
      final rhythm = tester.widget<HomeRhythmCard>(find.byType(HomeRhythmCard));
      expect(rhythm.entries.map((entry) => entry.id), contains('one'));
      await tester.ensureVisible(
        find.text('Your check-in is saved for today.'),
      );
      expect(find.text('Your check-in is saved for today.'), findsOneWidget);
      await tapCta(tester, 'View insights', AppRouter.insights);
    },
  );

  testWidgets('Mood history loads then invites logging', (tester) async {
    await mount(tester, const MoodHistoryScreen());
    expect(find.text('Your moods will appear here.'), findsOneWidget);
    await tapCta(tester, 'Log a mood', AppRouter.moodFeeling);
  });

  testWidgets('Mood history empty state disappears when a mood arrives', (
    tester,
  ) async {
    await mount(tester, const MoodHistoryScreen());
    final now = DateTime.now();
    await tester.runAsync(
      () => local.saveMoodEntry(
        MoodEntry(
          id: 'new',
          mood: 'calm',
          intensity: 4,
          createdAt: now,
          updatedAt: now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your moods will appear here.'), findsNothing);
    expect(find.byType(EmptyState), findsNothing);
  });

  testWidgets('Journal invitation opens editor', (tester) async {
    await mount(tester, const JournalScreen());
    expect(find.text('A private space for your thoughts.'), findsOneWidget);
    await tester.tap(find.text('Write your first entry'));
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorScreen), findsOneWidget);
  });

  testWidgets('Journal search includes query and clears it', (tester) async {
    await mount(tester, JournalSearchScreen(entries: const [], onOpen: (_) {}));
    await tester.enterText(find.byType(TextField), 'sleep');
    await tester.pumpAndSettle();
    expect(find.text("No entries match 'sleep'."), findsOneWidget);
    await tester.ensureVisible(find.text('Clear search'));
    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(find.byType(EmptyState), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('Notifications empty has no CTA', (tester) async {
    await mount(tester, const NotificationsScreen());
    expect(
      find.text("No new notifications for now. Check back later"),
      findsOneWidget,
    );
    expect(find.byType(FilledButton), findsNothing);
  });

  for (final count in [0, 1, 2]) {
    testWidgets('Insights invites logging with $count moods', (tester) async {
      final now = DateTime.now();
      await tester.runAsync(() async {
        for (var i = 0; i < count; i++) {
          await local.saveMoodEntry(
            MoodEntry(
              id: '$i',
              mood: 'calm',
              intensity: 5,
              createdAt: now,
              updatedAt: now,
            ),
          );
        }
      });
      await mount(tester, const InsightsHomeScreen());
      expect(find.text('Log a few moods to see patterns.'), findsOneWidget);
      await tapCta(tester, 'Log a mood', AppRouter.moodFeeling);
    });
  }

  testWidgets(
    'Insights status loading and failure do not show empty invitation',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: InsightsStatus(loading: true, failed: false, empty: true),
        ),
      );
      expect(find.byType(EmptyState), findsNothing);
      expect(find.byType(SkeletonLoader), findsOneWidget);
      await tester.pumpWidget(
        const MaterialApp(
          home: InsightsStatus(loading: false, failed: true, empty: true),
        ),
      );
      expect(find.byType(EmptyState), findsNothing);
    },
  );

  testWidgets('Insights invitation disappears when third mood arrives', (
    tester,
  ) async {
    await mount(tester, const InsightsHomeScreen());
    final now = DateTime.now();
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await local.saveMoodEntry(
          MoodEntry(
            id: 'arriving-$i',
            mood: 'calm',
            intensity: 5,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Log a few moods to see patterns.'), findsNothing);
    expect(find.text('This week'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(find.text('Average intensity'), findsOneWidget);
    expect(find.text('2.5 / 5'), findsOneWidget);
  });

  testWidgets('Journal invitation disappears when entry arrives', (
    tester,
  ) async {
    await mount(tester, const JournalScreen());
    final now = DateTime.now();
    await tester.runAsync(
      () => local.saveJournalEntry(
        JournalEntry(
          id: 'entry',
          type: 'free',
          title: 'A quiet evening',
          body: 'Resting today.',
          wordCount: 2,
          createdAt: now,
          updatedAt: now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A private space for your thoughts.'), findsNothing);
    expect(find.text('Resting today.'), findsOneWidget);
  });

  testWidgets('Journal explicit loading does not show invitation', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: JournalScreen(viewState: JournalViewState.loading),
      ),
    );
    expect(find.byType(EmptyState), findsNothing);
  });

  testWidgets(
    'Journal toolbar retains filters and composer without legacy rows',
    (tester) async {
      final now = DateTime.now();
      await tester.runAsync(() async {
        for (final type in ['free', 'voice']) {
          await local.saveJournalEntry(
            JournalEntry(
              id: type,
              type: type,
              title: '$type entry',
              body: '$type notes',
              wordCount: 2,
              createdAt: now,
              updatedAt: now,
            ),
          );
        }
      });
      await mount(tester, const JournalScreen());
      expect(find.text('free notes'), findsOneWidget);
      expect(find.text('🎤 Voice note'), findsOneWidget);
      expect(find.text("What's on your mind?"), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      await tester.tap(find.byTooltip('Filter journal entries'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<String>, 'Voice'),
      );
      await tester.pumpAndSettle();
      expect(find.text('free notes'), findsNothing);
      expect(find.text('🎤 Voice note'), findsOneWidget);
      await tester.tap(find.text('New entry'));
      await tester.pumpAndSettle();
      expect(find.text('Write freely'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('wellness-sheet-close')));
      await tester.pumpAndSettle();
      for (var attempt = 0; attempt < 2; attempt++) {
        await tester.tap(find.byTooltip('More options').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add a tag'));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.widgetWithText(TextField, 'Tag name'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('journal-tag-input')),
          'Unfinished tag',
        );
        await tester.tap(find.byKey(const ValueKey('wellness-sheet-close')));
        await tester.pumpAndSettle();
        expect(find.text('Add a tag'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Home initial loading does not show invitation', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    expect(find.text('Your first check-in starts here.'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Default content and quiz catalogs keep populated layout', (
    tester,
  ) async {
    await mount(tester, const ContentHomeScreen());
    expect(find.text('The Voice in Your Head'), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing);
    await mount(
      tester,
      QuizSelectionScreen(repository: _ApprovedQuizRepository()),
    );
    expect(find.text('PHQ-9 Depression Screening'), findsOneWidget);
    expect(find.text('GAD-7 Anxiety Assessment'), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing);
  });

  testWidgets('Chat history CTA returns a new conversation', (tester) async {
    Conversation? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<Conversation>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const ConversationHistoryScreen(conversations: []),
                  ),
                );
              },
              child: const Text('Open history'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open history'));
    await tester.pumpAndSettle();
    expect(find.text('Start your first conversation.'), findsOneWidget);
    expect(find.text('+ New conversation'), findsNothing);
    await tester.tap(find.text('Say hi'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.messages, isEmpty);
  });

  testWidgets('Follow-up explains why Continue is disabled', (tester) async {
    await mount(tester, const CrisisFollowUpScreen());
    final button = find.widgetWithText(AppButton, 'Continue');
    expect(tester.widget<AppButton>(button).onPressed, isNull);
    expect(find.text('Pick one to continue'), findsOneWidget);
    await tester.ensureVisible(find.text('Better than yesterday'));
    await tester.tap(find.text('Better than yesterday'));
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(button).onPressed, isNotNull);
    expect(find.text('Pick one to continue'), findsNothing);
  });

  testWidgets('Deletion screen offers both ways to confirm', (tester) async {
    await mount(tester, const AccountDeletionScreen());
    expect(find.text('Delete my account'), findsOneWidget);
    expect(find.text('Confirm with Google and delete'), findsOneWidget);
    expect(find.text('Account deleted.'), findsNothing);
  });

  testWidgets('Professional support opens Provider', (tester) async {
    await mount(tester, const ProfessionalHelpScreen());
    expect(find.byType(TextField), findsNothing);
    await tapCta(tester, 'Open Provider', AppRouter.provider);
  });

  testWidgets('Missing safety plan invites creation', (tester) async {
    await mount(tester, const PersistedSafetyPlanViewScreen());
    expect(
      find.text("Create a safety plan that's just for you."),
      findsOneWidget,
    );
    await tapCta(tester, 'Create my plan', AppRouter.safetyPlan);
  });

  testWidgets('Community empty topic invites sharing', (tester) async {
    await mount(tester, const CommunityHubScreen(posts: []));
    final sleepFilter = find.descendant(
      of: find.byType(ListView).first,
      matching: find.text('Sleep'),
    );
    await tester.ensureVisible(sleepFilter);
    await tester.tap(sleepFilter);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('No posts here yet. Share something when you’re ready.'),
    );
    expect(
      find.text('No posts here yet. Share something when you’re ready.'),
      findsOneWidget,
    );
    await tapCta(tester, 'Create a post', AppRouter.createPost);
  });

  testWidgets('Community empty feed invites sharing', (tester) async {
    await mount(tester, const CommunityHubScreen(posts: []));
    await tester.ensureVisible(
      find.text('No posts here yet. Share something when you’re ready.'),
    );
    expect(
      find.text('No posts here yet. Share something when you’re ready.'),
      findsOneWidget,
    );
    await tapCta(tester, 'Create a post', AppRouter.createPost);
  });

  testWidgets('Notifications invitation disappears when notification arrives', (
    tester,
  ) async {
    await mount(tester, const NotificationsScreen());
    await tester.runAsync(
      () =>
          EncryptedHive.box<AppNotification>(
            LocalDbService.appNotificationBoxName,
          ).put(
            'notice',
            AppNotification(
              id: 'notice',
              title: 'A new reminder',
              body: 'Take a moment.',
              type: 'reminder',
              read: false,
              createdAt: DateTime.now(),
            ),
          ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("No new notifications for now. Check back later"),
      findsNothing,
    );
    expect(find.text('A new reminder'), findsOneWidget);
  });

  testWidgets('Bookmarks invitation disappears when article arrives', (
    tester,
  ) async {
    await mount(tester, const SavedArticlesScreen());
    await tester.runAsync(
      () => EncryptedHive.box<SavedArticle>(LocalDbService.savedArticleBoxName)
          .put(
            'saved',
            SavedArticle(
              id: 'saved',
              articleId: 'article',
              title: 'A gentle read',
              excerpt: '',
              imageUrl: '',
              savedAt: DateTime.now(),
            ),
          ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save articles to read later.'), findsNothing);
    expect(find.text('A gentle read'), findsOneWidget);
  });

  testWidgets(
    'Community search invites a query and shows honest empty results',
    (tester) async {
      final previousDemo = DemoMode.instance.enabled;
      DemoMode.instance.enabled = true;
      addTearDown(() => DemoMode.instance.enabled = previousDemo);
      await mount(tester, const CommunitySearchScreen());
      expect(
        find.text('Type a word or topic to search community posts and groups.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'no-match-synthetic-search-9271',
      );
      await tester.pumpAndSettle();
      expect(find.text('No posts match your search.'), findsOneWidget);
      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      expect(find.text('No groups match your search.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(
        find.text('Type a word or topic to search community posts and groups.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Content feed has an empty featured state', (tester) async {
    await mount(tester, const ContentHomeScreen(featuredArticles: []));
    expect(find.text('New articles coming soon.'), findsOneWidget);
  });

  testWidgets('Empty category uses same article invitation', (tester) async {
    await mount(
      tester,
      const CategoryDetailScreen(extra: {'id': 'mindfulness'}),
    );
    expect(find.text('New articles coming soon.'), findsOneWidget);
  });

  testWidgets('Bookmarks invites exploring articles', (tester) async {
    await mount(tester, const SavedArticlesScreen());
    expect(find.text('Save articles to read later.'), findsOneWidget);
    await tapCta(tester, 'Explore articles', AppRouter.contentHome);
  });

  testWidgets('Quiz list handles an empty catalog', (tester) async {
    await mount(tester, const QuizSelectionScreen(availableQuizIds: {}));
    expect(find.text('No assessments are available yet'), findsOneWidget);
  });

  testWidgets('Quiz history invites exploring assessments', (tester) async {
    await mount(tester, const QuizHistoryScreen());
    expect(find.text('Your results will appear here.'), findsOneWidget);
    await tapCta(tester, 'Explore assessments', AppRouter.quizSelection);
  });

  testWidgets('Blocked users empty has no CTA', (tester) async {
    await mount(tester, const BlockedUsersScreen(blockedUsers: []));
    expect(find.text("You haven't blocked anyone."), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('EmptyState scrolls at large text sizes on small screens', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SizedBox(
              height: 180,
              child: EmptyState(
                title: 'Your first check-in starts here.',
                subtitle: 'A little room for your feelings.',
                primaryCtaLabel: 'Log your mood',
                onPrimaryCta: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Log your mood'));
    expect(tester.takeException(), isNull);
  });
}

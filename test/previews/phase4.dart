// Draws screens to PNGs without a phone or emulator. Not part of the test run
// (no _test suffix). Run:
//   flutter test --dart-define=INTERNAL_TEST_BUILD=true --dart-define=COZY_ENVIRONMENT=development test/previews/phase4.dart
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
import 'package:cozy_health/features/mood_check_in/presentation/mood_recording_controller.dart';
import 'package:cozy_health/features/journal/presentation/screens/journal_screen.dart';
import 'package:cozy_health/features/mood_check_in/presentation/screens/mood_feeling_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/insights_home_screen.dart';
import '../support/local_fonts.dart';
import '../support/mood_review_capture.dart';
import '../support/mood_recording_fakes.dart';
import 'package:cozy_health/features/journal/presentation/screens/journal_saved_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/mood_trend_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/triggers_analysis_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/sleep_mood_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/activity_mood_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/monthly_report_screen.dart';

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
    await captureMoodReview(tester, 'p4-$name-${dark ? 'dark' : 'light'}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  for (final dark in [false, true]) {
    final screens = <String, Widget Function()>{
      'journal': () => const JournalScreen(),
      'entry': () =>
          JournalEntryDetailScreen(entry: DemoMode.instance.journals.first),
      'jsaved': () =>
          JournalSavedScreen(entry: DemoMode.instance.journals.first),
      'history': () => const MoodHistoryScreen(),
      'day': () => MoodDetailViewScreen(entry: DemoMode.instance.moods.first),
      'insmood': () => const InsightsHomeScreen(),
      'trend': () => const MoodTrendScreen(),
      'triggers': () => const TriggersAnalysisScreen(),
      'sleep': () => const SleepMoodScreen(),
      'activity': () => const ActivityMoodScreen(),
      'month': () => const MonthlyReportScreen(),
      'msaved': () =>
          MoodCheckInSuccessScreen(entry: DemoMode.instance.moods.first),
    };
    for (final e in screens.entries) {
      testWidgets('${e.key} dark=$dark', (tester) async {
        await shot(tester, e.value(), e.key, dark);
      });
    }

    final pages = <String, (Widget Function(), List<Finder>)>{
      'pick': (() => const JournalScreen(), [find.text('+ New entry')]),
      'write': (() => const JournalEditorScreen(type: 'free'), []),
      'prompts': (() => const GuidedPromptsScreen(), []),
      'search': (
        () => const JournalScreen(),
        [find.byTooltip('Search journal')],
      ),
      'filter': (
        () => const JournalScreen(),
        [find.byTooltip('Tags and date range')],
      ),
      'actions': (
        () => JournalEntryDetailScreen(entry: DemoMode.instance.journals.first),
        [find.byTooltip('More')],
      ),
      'delete': (
        () => JournalEntryDetailScreen(entry: DemoMode.instance.journals.first),
        [find.byTooltip('More'), find.textContaining('Delete')],
      ),
    };
    for (final p in pages.entries) {
      testWidgets('${p.key} dark=$dark', (tester) async {
        await shot(
          tester,
          p.value.$1(),
          p.key,
          dark,
          then: () async {
            for (final target in p.value.$2) {
              await tester.tap(target.first);
              for (var i = 0; i < 10; i++) {
                await tester.pump(const Duration(milliseconds: 100));
              }
            }
          },
        );
      });
    }
    testWidgets('mood steps dark=$dark', (tester) async {
      final flow = MoodRecordingController(
        initialMood: 'angry',
        repository: MemoryMoodRepository(),
        drafts: MemoryMoodDrafts(),
        wellness: MemoryMoodCatalog(),
        accountScope: () => 'preview',
        accountChanges: const Stream.empty(),
      );
      addTearDown(flow.dispose);
      var step = 1;
      await shot(
        tester,
        MoodFeelingScreen(controller: flow, initialMood: 'angry'),
        'step0',
        dark,
        then: () async {
          Future<void> settle() async {
            for (var i = 0; i < 8; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
          }

          Future<void> tapKey(String key) async {
            await tester.ensureVisible(find.byKey(ValueKey(key)));
            await tester.tap(find.byKey(ValueKey(key)));
            await settle();
          }

          Future<void> snap() async => captureMoodReview(
            tester,
            'p4-step${step++}-${dark ? 'dark' : 'light'}',
          );
          await tapKey('recording-hit-expressions-angry-resentful');
          await snap();
          await tapKey('recording-continue');
          await snap();
          await tapKey('recording-continue');
          await tapKey('cause-group-Work');
          await snap();
          await tapKey('recording-continue');
          await snap();
          await tapKey('recording-continue');
          await snap();
        },
      );
    });
  }
}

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
import 'package:cozy_health/core/data/placeholder_data.dart';
import 'package:cozy_health/features/community/presentation/screens/comments_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_guidelines_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_search_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/create_post_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/post_detail_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/topics_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/user_profile_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_hub_screen.dart';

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
    await captureMoodReview(tester, 'p5b-$name-${dark ? 'dark' : 'light'}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  for (final dark in [false, true]) {
    final post = PlaceholderData.posts().first;
    final screens = <String, Widget Function()>{
      'hub': () => const CommunityHubScreen(),
      'post': () => PostDetailScreen(post: post),
      'comments': () => CommentsScreen(post: post),
      'write': () => const CreatePostScreen(),
      'rules': () => const CommunityGuidelinesScreen(),
      'search': () => const CommunitySearchScreen(),
      'groups': () => const TopicsScreen(),
      'profile': () => UserProfileScreen(extra: post),
      'invite': () => const ProviderHubScreen(),
    };
    for (final e in screens.entries) {
      testWidgets('${e.key} dark=$dark', (tester) async {
        await shot(tester, e.value(), e.key, dark);
      });
    }
    testWidgets('chat dark=$dark', (tester) async {
      final settings = await LocalDbService().settingsBox();
      await tester.runAsync(
        () => settings.put('provider_conversations_v1', {
          'threads': [
            {'id': 1, 'name': 'Dr. Avery'},
          ],
          'messages': {
            '1': [
              {
                'id': 1,
                'content': 'Good to hear from you. How was your week?',
                'sender': 'provider',
                'created_at': '2026-12-19T10:00:00Z',
              },
              {
                'id': 2,
                'content': 'Busy, but I slept better.',
                'sender': 'patient',
                'created_at': '2026-12-19T10:05:00Z',
              },
            ],
          },
        }),
      );
      addTearDown(
        () =>
            tester.runAsync(() => settings.delete('provider_conversations_v1')),
      );
      await shot(tester, const ProviderHubScreen(), 'chat', dark);
    });
  }
}

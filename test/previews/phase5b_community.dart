import 'package:cozy_health/features/community/data/community_moderation_state.dart';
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
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_search_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/create_post_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/post_detail_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/user_profile_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_moderation_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/post_result_screen.dart';

class _Decisions extends CommunityModerationState {
  _Decisions() : super.testing() {
    data = {
      'active_ban': null,
      'decisions': [
        {
          'id': 'd1',
          'kind': 'removal',
          'reason': 'Spam or scam',
          'status': 'active',
          'expires_at': null,
          'created_at': '2026-12-12',
        },
      ],
      'appeals': <Map<String, dynamic>>[],
    };
  }
  @override
  Future<void> refresh() async => notifyListeners();
}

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
    await captureMoodReview(tester, 'p5d-$name-${dark ? 'dark' : 'light'}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  for (final dark in [false, true]) {
    final post = PlaceholderData.posts().first;
    Future<void> taps(WidgetTester tester, List<Finder> targets) async {
      for (final target in targets) {
        if (target.evaluate().isEmpty) {
          debugPrint('MISSING $target');
          return;
        }
        await tester.tap(target.first, warnIfMissed: false);
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
    }

    final screens = <String, (Widget Function(), List<Finder> Function())>{
      'groups': (() => const CommunityHubScreen(), () => [find.text('Groups')]),
      'options': (
        () => PostDetailScreen(post: post),
        () => [find.byIcon(Icons.more_horiz)],
      ),
      'report': (
        () => PostDetailScreen(post: post),
        () => [find.byIcon(Icons.more_horiz), find.textContaining('Report')],
      ),
      'block': (
        () => PostDetailScreen(post: post),
        () => [find.byIcon(Icons.more_horiz), find.textContaining('Block')],
      ),
      'who': (
        () => const CreatePostScreen(),
        () => [find.text('Posting with your name')],
      ),
      'posted': (() => const PostResultScreen(pending: false), () => []),
      'review': (() => const PostResultScreen(pending: true), () => []),
      'decisions': (
        () => CommunityModerationScreen(state: _Decisions()),
        () => [],
      ),
      'member': (
        () => UserProfileScreen(
          extra: {...post, 'authorId': 'u1'},
          loadPosts: (_) async => [
            {
              'id': 'p1',
              'author': {'id': 'u1', 'name': 'sarahchen'},
              'body': 'I took a short walk today and noticed the birds.',
              'created_at': '2h',
              'mood': 'Anxiety',
              'like_count': 12,
              'comment_count': 2,
            },
          ],
        ),
        () => [],
      ),
      'none': (() => const CommunitySearchScreen(), () => []),
    };
    for (final e in screens.entries) {
      testWidgets('${e.key} dark=$dark', (tester) async {
        DemoMode.instance.enabled = true;
        addTearDown(() => DemoMode.instance.enabled = false);
        await shot(
          tester,
          e.value.$1(),
          e.key,
          dark,
          then: () async {
            if (e.key == 'none') {
              await tester.enterText(find.byType(TextField).first, 'zzzz');
              for (var i = 0; i < 8; i++) {
                await tester.pump(const Duration(milliseconds: 100));
              }
            }
            await taps(tester, e.value.$2());
          },
        );
      });
    }
  }
}

// Draws screens to PNGs without a phone or emulator. Not part of the test run
// (no _test suffix). Run:
//   flutter test --dart-define=INTERNAL_TEST_BUILD=true --dart-define=COZY_ENVIRONMENT=development test/previews/phase5b.dart
// Output: build/mood-selection-review/p4-*.png
import '../features/settings/provider_hub_test.dart'
    show MessagingApi, PreviewMessagingApi;
import 'package:cozy_health/features/settings/data/settings_service.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_access_log_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_resources_screen.dart';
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
    await tester.runAsync(
      () => tester.pumpWidget(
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
      ),
    );
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (then != null) await then();
    await captureMoodReview(tester, 'p5c-$name-${dark ? 'dark' : 'light'}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  MessagingApi api({bool connected = true}) {
    final a = connected ? PreviewMessagingApi() : MessagingApi();
    a.connected = connected;
    a.messages.addAll([
      {
        'id': 1,
        'sender': 'provider',
        'content': 'How was your week?',
        'records': [],
        'created_at': '2026-12-18T10:00:00Z',
      },
      {
        'id': 2,
        'sender': 'patient',
        'content': '',
        'created_at': '2026-12-19T10:05:00Z',
        'records': [
          {
            'id': 'mood-1',
            'type': 'moods',
            'owner': {'name': 'Tomi', 'initials': 'T'},
            'data': {
              'mood': 'calm',
              'intensity': 3,
              'created_at': '2026-12-19T09:00:00Z',
            },
          },
        ],
      },
    ]);
    return a;
  }

  for (final dark in [false, true]) {
    final steps = <String, List<Finder> Function()>{
      'chat': () => [],
      'menu': () => [find.byTooltip('Provider options')],
      'profile': () => [find.byKey(const ValueKey('provider-profile'))],
      'plus': () => [find.byTooltip('Share a record')],
      'pick': () => [
        find.byTooltip('Share a record'),
        find.text('Mood check-in').last,
      ],
      'preview': () => [
        find.byTooltip('Share a record'),
        find.text('Mood check-in').last,
        find.text('Feeling calm').last,
      ],
    };
    for (final e in steps.entries) {
      testWidgets('${e.key} dark=$dark', (tester) async {
        final service = api();
        await shot(
          tester,
          ProviderHubScreen(
            apiClient: service,
            settingsService: SettingsService(apiClient: service),
          ),
          e.key,
          dark,
          then: () async {
            await settle(tester);
            for (final target in e.value()) {
              if (target.evaluate().isEmpty) break;
              await tester.tap(target, warnIfMissed: false);
              await settle(tester);
            }
          },
        );
      });
    }
    final pages = <String, Widget Function()>{
      'connected': () =>
          ProviderScreen(settingsService: SettingsService(apiClient: api())),
      'none': () => ProviderScreen(
        settingsService: SettingsService(apiClient: api(connected: false)),
      ),
      'chatnone': () {
        final a = api(connected: false);
        return ProviderHubScreen(
          apiClient: a,
          settingsService: SettingsService(apiClient: a),
        );
      },
      'log': () => ProviderAccessLogScreen(
        settingsService: SettingsService(apiClient: api()),
      ),
      'resources': () => ProviderResourcesScreen(
        settingsService: SettingsService(apiClient: api()),
      ),
    };
    for (final e in pages.entries) {
      testWidgets('${e.key} dark=$dark', (tester) async {
        await shot(tester, e.value(), e.key, dark, then: () => settle(tester));
      });
    }
  }
}

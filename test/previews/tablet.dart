// Draws the main screens at tablet size, upright and sideways. Not part of the
// test run.
//   flutter test --no-pub --dart-define=COZY_ENVIRONMENT=development test/previews/tablet.dart
// Output: build/mood-selection-review/tab-*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cozy_health/core/data/demo_mode.dart';
import 'package:cozy_health/core/models/app_notification.dart';
import 'package:cozy_health/core/models/chat_conversation.dart';
import 'package:cozy_health/core/models/chat_message.dart';
import 'package:cozy_health/core/models/journal_entry.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/models/quiz_attempt.dart';
import 'package:cozy_health/core/models/saved_article.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/features/activity/presentation/screens/activity_screens.dart';
import 'package:cozy_health/features/auth/presentation/screens/login_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import 'package:cozy_health/features/home/presentation/screens/home_screen.dart';
import 'package:cozy_health/features/journal/presentation/screens/journal_screen.dart';
import 'package:cozy_health/features/mood_check_in/presentation/screens/mood_feeling_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/settings_screen.dart';
import 'package:cozy_health/utils/screen_util.dart';
import 'package:cozy_health/features/home/presentation/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_fonts.dart';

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
    directory = await Directory.systemTemp.createTemp('cozy_tablet_');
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
    DemoMode.instance.enabled = true;
    final settings = await LocalDbService().settingsBox();
    await settings.put('has_seen_tour', true);
  });

  final screens = <String, Widget Function()>{
    'tabs': () => const MainScreen(),
    'home': () => const HomeScreen(),
    'activity': () => const ActivityScreen(),
    'community': () => const CommunityHubScreen(),
    'journal': () => const JournalScreen(),
    'settings': () => const SettingsScreen(),
    'checkin': () => const MoodFeelingScreen(),
    'login': () => const LoginScreen(),
  };

  for (final (shape, size) in const [
    ('up', Size(834, 1194)),
    ('side', Size(1194, 834)),
    ('fold', Size(884, 841)),
    ('duo-up', Size(669, 951)),
    ('duo-side', Size(951, 669)),
    ('duo-closed', Size(466, 678)),
    ('phone', Size(390, 844)),
  ]) {
    for (final MapEntry(key: name, value: create) in screens.entries) {
      for (final dark in [false, true]) {
        testWidgets('$name $shape dark=$dark', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                name: name == 'tabs'
                    ? 'home'
                    : name == 'community'
                    ? 'communityHub'
                    : name,
                builder: (_, _) => create(),
              ),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            RepaintBoundary(
              key: const ValueKey('capture'),
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: (dark ? AppTheme.dark : AppTheme.light).copyWith(
                  platform: shape.startsWith('duo') ? TargetPlatform.iOS : null,
                ),
                routerConfig: router,
                builder: (context, child) {
                  ScreenUtil.init(context);
                  return child!;
                },
              ),
            ),
          );
          for (var i = 0; i < 12; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 40)),
            );
            await tester.pump(const Duration(milliseconds: 150));
          }
          Future<void> capture(String suffix) async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture')),
            );
            await tester.runAsync(() async {
              final image = await boundary.toImage();
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                'build/mood-selection-review/tab-$name-$shape$suffix${dark ? '-dark' : ''}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }

          await capture('');
          // The other tabs beside the side bar.
          if (name == 'tabs' && shape.startsWith('duo-') && !dark) {
            for (final tab in [
              'Activity',
              'Provider',
              'Community',
              'Journal',
            ]) {
              await tester.tap(find.bySemanticsLabel(tab).last);
              for (var i = 0; i < 12; i++) {
                await tester.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 40)),
                );
                await tester.pump(const Duration(milliseconds: 150));
              }
              await capture('-$tab');
            }
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        });
      }
    }
  }
}

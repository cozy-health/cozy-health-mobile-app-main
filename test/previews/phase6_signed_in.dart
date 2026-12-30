import 'package:cozy_health/features/settings/presentation/screens/active_sessions_screen.dart';
import '../features/settings/active_sessions_test.dart' show Sessions;
import '../support/mood_review_capture.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/features/settings/presentation/screens/notification_preferences_screen.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/token_storage.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/features/settings/presentation/screens/profile_view_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/subscription_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../support/repository_fixture.dart';
import '../support/mobile_sync_contract.dart';
import '../support/local_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = RepositoryFixture<MoodEntry>(
    LocalDbService.moodBoxName,
    MoodEntryAdapter(),
  );
  final local = LocalDbService();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await fixture.open();
    registerSyncAdapters();
    await installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    );
  });
  setUp(() async {
    await local.waitForSyncIdle();
    await local.activateAccount('42');
    await local.clearAllUserData();
    await TokenStorage().saveToken('synthetic-session');
    fixture.body = {'data': []};
  });
  tearDownAll(fixture.close);

  for (final dark in [false, true]) {
    final suffix = dark ? 'dark' : 'light';
    Future<void> draw(WidgetTester tester, Widget screen, String name) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark : AppTheme.light,
            builder: (context, child) => RepaintBoundary(
              key: const ValueKey('capture'),
              child: child!,
            ),
            home: screen,
          ),
        );
        for (var i = 0; i < 25; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
          await tester.pump(const Duration(milliseconds: 100));
        }
      });
      await captureMoodReview(tester, 'p6-$name-$suffix');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    }

    Future<void> profile(WidgetTester tester) => tester.runAsync(() async {
      await local.saveUserProfile(
        UserProfile(
          id: '42',
          name: 'Tomi Okafor',
          email: 'tomi@example.com',
          pushConsent: true,
          notificationsMaster: true,
          updatedAt: DateTime.now(),
        ),
      );
    });

    testWidgets('notif $suffix', (tester) async {
      local.syncPaused = true;
      await profile(tester);
      await draw(tester, const NotificationPreferencesScreen(), 'notif');
    });
    testWidgets('devices $suffix', (tester) async {
      await draw(tester, ActiveSessionsScreen(repository: Sessions()), 'devices');
    });
    testWidgets('plan $suffix', (tester) async {
      fixture.body = {
        'data': {
          'packages': [
            {'tier': 'student', 'package_name': 'Student', 'price': '5000', 'yearly_price': 48000, 'currency': 'NGN', 'currency_decimals': 0, 'annual_discount': 20, 'features': ['Journaling']},
            {'tier': 'premium', 'package_name': 'Premium', 'price': '10500', 'yearly_price': 96000, 'currency': 'NGN', 'currency_decimals': 0, 'annual_discount': 20, 'features': ['Journaling']},
          ],
        },
      };
      await draw(tester, const SubscriptionScreen(deferBilling: true), 'plan');
    });
    testWidgets('profileview $suffix', (tester) async {
      await profile(tester);
      await draw(tester, const ProfileViewScreen(), 'profilesigned');
    });
  }
}

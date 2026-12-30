import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'package:cozy_health/core/models/user_preferences.dart';
import 'package:cozy_health/core/models/sync_item.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/services/onboarding_service.dart';
import 'package:cozy_health/core/services/personalization_service.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:cozy_health/features/onboarding/data/onboarding_data.dart';
import 'package:cozy_health/features/personalization/presentation/screens/personalization_screen.dart';
import 'package:cozy_health/core/widgets/app_pressable.dart';
import 'package:cozy_health/core/services/home_suggestions.dart';
import '../../support/local_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final local = LocalDbService();
  late Directory directory;
  final boundaryKey = GlobalKey();
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await installLocalTestFonts();
    directory = await Directory.systemTemp.createTemp('cozy_onboarding_test_');
    Hive.init(directory.path);
    await local.preferencesBox();
    await local.settingsBox();
    await EncryptedHive.openBox<String>(LocalDbService.syncQueueBoxName);
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await (await local.preferencesBox()).clear();
    await (await local.settingsBox()).clear();
    await local.syncQueueBox.clear();
  });
  tearDownAll(() async {
    resetLocalTestFonts();
    await Hive.close();
    Hive.resetAdapters();
    await directory.delete(recursive: true);
  });

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(375, 812),
    double textScale = 1,
    bool reduceMotion = false,
    Brightness brightness = Brightness.light,
    bool preferences = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: preferences
          ? AppRouter.personalization
          : AppRouter.onboarding,
      routes: [
        GoRoute(
          path: AppRouter.onboarding,
          builder: (_, _) => const OnboardingScreen(),
        ),
        GoRoute(
          path: AppRouter.personalization,
          builder: (_, _) => const PersonalizationScreen(),
        ),
        for (final route in [
          AppRouter.home,
          AppRouter.createAccount,
          AppRouter.welcome,
          AppRouter.login,
        ])
          GoRoute(
            path: route,
            builder: (_, _) => Scaffold(body: Text('destination:$route')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 44, bottom: 34),
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(textScale),
          ),
          child: RepaintBoundary(key: boundaryKey, child: child!),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final page in OnboardingData.pages) {
        await precacheImage(
          AssetImage(page.asset),
          boundaryKey.currentContext!,
        );
      }
    });
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> finish(
    WidgetTester tester,
    String text, {
    bool fails = false,
  }) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.text(text)));
    await tester.runAsync(() async {
      await tester.tap(find.text(text));
      for (var i = 0; i < 100; i++) {
        if (router.routeInformationProvider.value.uri.path == AppRouter.home) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
        if (fails && i > 10) break;
      }
    });
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('ONBOARDING_SCREENSHOTS')) return;
    await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final output = Directory('build/onboarding-review');
      await output.create(recursive: true);
      await File(
        '${output.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets('Introduction advances with Next and ends at account choice', (
    tester,
  ) async {
    await mount(tester);
    for (final page in OnboardingData.pages.skip(1)) {
      await tap(tester, 'Next');
      expect(find.text(page.title), findsOneWidget);
    }
    await tap(tester, 'Continue');
    expect(find.text('destination:${AppRouter.welcome}'), findsOneWidget);
    expect(await OnboardingService().hasCompletedOnboarding(), isTrue);
  });

  testWidgets('Reduce Motion uses the static first-page artwork in dark mode', (
    tester,
  ) async {
    await mount(tester, reduceMotion: true, brightness: Brightness.dark);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/png/cozy-onboarding-v2.webp',
      ),
      findsNothing,
    );
    expect(find.text('Understand your emotions'), findsOneWidget);
  });

  testWidgets(
    'Page bar stays put and follows the finger, including reduced motion',
    (tester) async {
      await mount(tester, reduceMotion: true);
      final bar = find.byKey(const ValueKey('intro-page-bar'));
      expect(bar, findsOneWidget);
      final start = tester.getTopLeft(bar);
      final pages = find.byType(PageView);
      final drag = await tester.startGesture(tester.getCenter(pages));
      await drag.moveBy(const Offset(-32, 0));
      await tester.pump();
      await drag.moveBy(Offset(-tester.getSize(pages).width * .25, 0));
      await tester.pump();
      final moved = tester.getTopLeft(bar);
      // Part way to the next segment, on the same line.
      expect(moved.dx, greaterThan(start.dx));
      expect(moved.dx, lessThan(start.dx + tester.getSize(bar).width));
      expect(moved.dy, start.dy);
      await drag.cancel();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'One introduction leads to account choice with no preferences required',
    (tester) async {
      await mount(tester);
      expect(await OnboardingService().hasCompletedOnboarding(), isFalse);
      await capture(tester, 'intro-emotions');
      await tap(tester, 'Skip');
      expect(find.text('destination:${AppRouter.welcome}'), findsOneWidget);
      expect(await OnboardingService().hasCompletedOnboarding(), isTrue);
      expect(await local.getUserPreferences(), isNull);
      expect(local.syncQueueBox.values, isEmpty);
    },
  );

  testWidgets(
    'Optional information retains community and privacy introductions',
    (tester) async {
      await mount(tester);
      await tap(tester, 'Next');
      expect(find.text(OnboardingData.pages[1].title), findsOneWidget);
      await tap(tester, 'Next');
      expect(find.text(OnboardingData.pages[2].title), findsOneWidget);
      await capture(tester, 'intro-information');
      expect(await OnboardingService().hasCompletedOnboarding(), isFalse);
      expect(await local.getUserPreferences(), isNull);
    },
  );

  testWidgets('Interrupted introduction restarts without saving anything', (
    tester,
  ) async {
    await mount(tester);
    await tap(tester, 'Next');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await OnboardingService().hasCompletedOnboarding(), isFalse);
    expect(local.syncQueueBox.values, isEmpty);
    await mount(tester);
    expect(find.text(OnboardingData.pages.first.title), findsOneWidget);
    await tap(tester, 'Skip');
    expect(await OnboardingService().hasCompletedOnboarding(), isTrue);
    expect(find.text('destination:${AppRouter.welcome}'), findsOneWidget);
  });

  testWidgets(
    'Both preference groups retain choices and are used for Home guidance',
    (tester) async {
      await mount(tester, preferences: true);
      await tap(tester, 'Anxiety');
      await tap(tester, 'Sleep');
      await tap(tester, 'Anxiety');
      await tap(tester, 'Work');
      await tap(tester, 'Family');
      final sleep = find.byKey(const ValueKey('preference-Sleep'));
      await tester.ensureVisible(sleep);
      expect(tester.widget<AppPressable>(sleep).selected, isTrue);
      await capture(tester, 'preferences-selected');
      await finish(tester, 'Continue');
      final saved = await local.getUserPreferences();
      expect(saved!.focusAreas, ['Sleep']);
      expect(saved.currentChallenges, ['Work', 'Family']);
      expect(saved.skipped, isFalse);
      expect(saved.completedAt.isUtc, isTrue);
      expect(find.text('destination:${AppRouter.home}'), findsOneWidget);
      expect(homeSuggestions(saved).first.id, 'onboarding_challenge_work');
      expect(homeSuggestions(saved).first.reason, contains('work'));
      expect(
        (await local.settingsBox()).get('onboarding_preferences'),
        saved.toJson(),
      );
      expect((await local.settingsBox()).get('has_seen_tour'), isFalse);
      expect(
        await PersonalizationService().hasCompletedPersonalization(),
        isTrue,
      );
      final queued = SyncItem.fromJson(local.syncQueueBox.values.single);
      expect(queued.type, 'user_preferences');
      expect(queued.payload!['focus_areas'], ['Sleep']);
      expect(queued.payload!['current_challenges'], ['Work', 'Family']);
    },
  );

  testWidgets(
    'Skip preferences explicitly continues without either answer group',
    (tester) async {
      await mount(tester, preferences: true);
      await tap(tester, 'Stress');
      await tap(tester, 'Health');
      await finish(tester, 'Skip without saving');
      final saved = await local.getUserPreferences();
      expect(saved!.focusAreas, isEmpty);
      expect(saved.currentChallenges, isEmpty);
      expect(saved.checkInFrequency, 'A few times a week');
      expect(saved.skipped, isTrue);
      expect(find.text('destination:${AppRouter.home}'), findsOneWidget);
      expect(homeSuggestions(saved), isEmpty);
    },
  );

  testWidgets('Continue without selections is also valid', (tester) async {
    await mount(tester, preferences: true);
    await finish(tester, 'Continue');
    final saved = await local.getUserPreferences();
    expect(saved!.focusAreas, isEmpty);
    expect(saved.currentChallenges, isEmpty);
    expect(saved.skipped, isTrue);
    expect(find.text('destination:${AppRouter.home}'), findsOneWidget);
  });

  testWidgets('Existing fields and tour completion survive preference save', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await local.saveUserPreferences(
        UserPreferences(
          focusAreas: [],
          currentChallenges: ['Family'],
          checkInFrequency: 'Daily',
          attribution: 'Friend',
          completedAt: DateTime.utc(2026),
          skipped: false,
        ),
      );
      await (await local.settingsBox()).put('has_seen_tour', true);
    });
    await mount(tester, preferences: true);
    await finish(tester, 'Skip preferences');
    final saved = await local.getUserPreferences();
    expect(saved!.checkInFrequency, 'Daily');
    expect(saved.currentChallenges, ['Family']);
    expect(saved.attribution, 'Friend');
    expect((await local.settingsBox()).get('has_seen_tour'), isTrue);
    expect(local.syncQueueBox.length, 1);
  });

  testWidgets(
    'Failed preference save stays on preferences and can be retried',
    (tester) async {
      await mount(tester, preferences: true);
      await tap(tester, 'Work');
      late Box<int> wrongBox;
      await tester.runAsync(() async {
        await local.syncQueueBox.close();
        wrongBox = await EncryptedHive.openBox<int>(
          LocalDbService.syncQueueBoxName,
        );
      });
      await finish(tester, 'Continue', fails: true);
      expect(
        find.text("We couldn't save your choices. Please try again."),
        findsOneWidget,
      );
      expect(
        await PersonalizationService().hasCompletedPersonalization(),
        isFalse,
      );
      expect(find.text('Continue'), findsOneWidget);
      await tester.runAsync(() async {
        await wrongBox.close();
        await EncryptedHive.openBox<String>(LocalDbService.syncQueueBoxName);
      });
      await finish(tester, 'Continue');
      expect(find.text('destination:${AppRouter.home}'), findsOneWidget);
      expect((await local.getUserPreferences())!.currentChallenges, ['Work']);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(375, 812),
    const Size(667, 375),
  ]) {
    testWidgets(
      'Intro and preferences remain usable at $size and enlarged text',
      (tester) async {
        await mount(tester, size: size, textScale: 2, reduceMotion: true);
        await tap(tester, 'Skip');
        expect(find.text('destination:${AppRouter.welcome}'), findsOneWidget);
        await mount(
          tester,
          size: size,
          textScale: 2,
          reduceMotion: true,
          preferences: true,
        );
        await tap(tester, 'Work');
        await finish(tester, 'Continue');
        expect(find.text('destination:${AppRouter.home}'), findsOneWidget);
        expect((await local.getUserPreferences())!.currentChallenges, ['Work']);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Introduction inherits dark appearance and optional information returns',
    (tester) async {
      await mount(tester, brightness: Brightness.dark);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
      await tap(tester, 'Next');
      expect(find.text(OnboardingData.pages[1].title), findsOneWidget);
      await capture(tester, 'intro-dark');
    },
  );

  test('Preference adapter persists after reopening', () async {
    final preferences = UserPreferences(
      focusAreas: ['Sleep'],
      currentChallenges: ['Work'],
      checkInFrequency: 'Daily',
      completedAt: DateTime.utc(2026, 10, 8),
      skipped: false,
    );
    await local.saveUserPreferences(preferences);
    await (await local.preferencesBox()).close();
    expect((await local.getUserPreferences())!.toJson(), preferences.toJson());
  });
}

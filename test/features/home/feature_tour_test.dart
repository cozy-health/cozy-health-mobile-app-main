import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as font_test;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/models/journal_entry.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/core/models/app_notification.dart';
import 'package:cozy_health/features/home/presentation/screens/main_screen.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/features/home/presentation/widgets/feature_tour.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late Box<dynamic> settings;
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    // Use Flutter's bundled font for font aliases; tests never fetch fonts.
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = <String, ByteData>{};
    for (final path in manifest.listAssets()) {
      assets[path] = await rootBundle.load(path);
    }
    final font = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
    font_test.assetManifest = _TourFontManifest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final path = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          return path.startsWith('test-fonts/') ? font : assets[path];
        });
    directory = await Directory.systemTemp.createTemp('cozy_tour_test_');
    Hive.init(directory.path);
    settings = await LocalDbService().settingsBox();
    GoogleFonts.config.allowRuntimeFetching = false;
    Hive.registerAdapter(MoodEntryAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(UserProfileAdapter());
    Hive.registerAdapter(AppNotificationAdapter());
    await EncryptedHive.openBox<MoodEntry>(LocalDbService.moodBoxName);
    await EncryptedHive.openBox<JournalEntry>(LocalDbService.journalBoxName);
    await EncryptedHive.openBox<UserProfile>(LocalDbService.userProfileBoxName);
    await EncryptedHive.openBox<AppNotification>(
      LocalDbService.appNotificationBoxName,
    );
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.clear();
    await settings.put('new_account_tour_pending', true);
  });
  tearDownAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
    font_test.assetManifest = null;
    await Hive.close();
    Hive.resetAdapters();
    await directory.delete(recursive: true);
  });

  Future<void> mount(
    WidgetTester tester, {
    bool reduceMotion = true,
    double textScale = 1,
    double heroHeight = 150,
  }) async {
    final targets = FeatureTourTargets();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: reduceMotion,
            size: tester.view.physicalSize / tester.view.devicePixelRatio,
            textScaler: TextScaler.linear(textScale),
          ),
          child: FeatureTour(
            targets: targets,
            child: Scaffold(
              body: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(
                            key: targets.hero,
                            width: 300,
                            height: heroHeight,
                            child: const Center(child: Text('Mood hero')),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        key: targets.journal,
                        onPressed: () {},
                        tooltip: 'What would you like to do?',
                        icon: const Icon(Icons.add),
                      ),
                      IconButton(
                        key: targets.provider,
                        onPressed: () {},
                        tooltip: 'Your provider',
                        icon: const Icon(Icons.chat),
                      ),
                      SizedBox(
                        key: targets.crisis,
                        width: 56,
                        height: 56,
                        child: const Icon(Icons.favorite_border),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    if (text == 'Skip' || text == 'Done' || text == 'Skip tour') {
      await tester.runAsync(() => tester.tap(find.text(text)));
    } else {
      await tester.tap(find.text(text));
    }
    // The coach-mark package inserts the overlay on a zero-delay timer,
    // then schedules a separate timer when the spotlight widget builds.
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  Future<void> flush(WidgetTester tester) async {
    // Let real file I/O and the widget test's fake microtask queue both progress.
    // Checking the in-memory flag alone does not await Hive's disk write.
    var closed = false;
    settings.close().then((_) => closed = true);
    for (var i = 0; i < 100 && !closed; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(closed, isTrue);
    await tester.runAsync(
      () async => settings = await LocalDbService().settingsBox(),
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [
    Size(360, 640),
    Size(390, 844),
    Size(430, 932),
    Size(768, 1024),
    Size(1024, 768),
  ]) {
    testWidgets('Tour pointers track all four targets at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, textScale: 2);
      final targets = tester
          .widget<FeatureTour>(find.byType(FeatureTour))
          .targets!;
      for (final key in [
        targets.hero,
        targets.journal,
        targets.provider,
        targets.crisis,
      ]) {
        final rect = tester.getRect(find.byKey(key));
        final pointer = tester.getRect(
          find.byKey(const ValueKey('tour-pointer')),
        );
        expect(pointer.center.dx, closeTo(rect.center.dx, 1));
        final gap = key == targets.hero
            ? pointer.top - rect.bottom
            : rect.top - pointer.bottom;
        expect(gap, inInclusiveRange(0, 25));
        await tap(tester, 'Next');
        expect(tester.takeException(), isNull);
      }
      expect(find.byKey(const ValueKey('tour-pointer')), findsNothing);
    });
  }

  testWidgets(
    'A tall check-in leaves both first-step buttons visible on compact phones',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, heroHeight: 520);
      expect(find.text('Next').hitTestable(), findsOneWidget);
      expect(find.text('Skip tour').hitTestable(), findsOneWidget);
      final pointer = tester.getCenter(
        find.byKey(const ValueKey('tour-pointer')),
      );
      expect(
        tester
            .getRect(
              find.byKey(
                tester
                    .widget<FeatureTour>(find.byType(FeatureTour))
                    .targets!
                    .hero,
              ),
            )
            .contains(pointer),
        isTrue,
      );
    },
  );

  testWidgets('Tour starts by itself on first Home', (tester) async {
    await mount(tester);
    expect(find.text("Log how you're feeling"), findsOneWidget);
    expect(find.text('Tour 1 of 5'), findsOneWidget);
  });

  testWidgets('A fresh install shows the tour with no account flags', (
    tester,
  ) async {
    await tester.runAsync(() => settings.delete('new_account_tour_pending'));
    await mount(tester);
    expect(find.text("Log how you're feeling"), findsOneWidget);
  });

  testWidgets('Seen tour never returns', (tester) async {
    await tester.runAsync(() => settings.put('has_seen_tour', true));
    await mount(tester);
    expect(find.text("Log how you're feeling"), findsNothing);
  });

  testWidgets('Skipping the tour persists has_seen_tour', (tester) async {
    await mount(tester);
    await tap(tester, 'Skip tour');
    await flush(tester);
    expect(settings.get('has_seen_tour'), isTrue);
    expect(find.text("Log how you're feeling"), findsNothing);
  });

  testWidgets('All four targets and completion render in order', (
    tester,
  ) async {
    await mount(tester);
    final messages = [
      "Log how you're feeling",
      'Keep a private journal',
      'Talk to your provider',
      'Get help when you need it',
      "You're all set",
    ];
    for (var i = 0; i < messages.length; i++) {
      expect(find.text(messages[i]), findsOneWidget);
      expect(find.text('Tour ${i + 1} of 5'), findsOneWidget);
      await tap(tester, i == messages.length - 1 ? 'Done' : 'Next');
    }
    await flush(tester);
    expect(settings.get('has_seen_tour'), isTrue);
    expect(find.text("You're all set"), findsNothing);
  });

  testWidgets('Completed tour stays hidden on next visit', (tester) async {
    await mount(tester);
    await tap(tester, 'Skip tour');
    await flush(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await mount(tester);
    expect(find.text("Log how you're feeling"), findsNothing);
  });

  testWidgets('Card entrance settles without repeating animation', (
    tester,
  ) async {
    await mount(tester, reduceMotion: false);
    expect(find.text("Log how you're feeling"), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tap(tester, 'Skip tour');
    await flush(tester);
  });

  testWidgets('Disposing active tour removes its overlay', (tester) async {
    await mount(tester);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Another screen'))),
    );
    await tester.pumpAndSettle();
    expect(find.text("Log how you're feeling"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Coach marks remain usable on a small screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, textScale: 2);
    expect(find.text("Log how you're feeling"), findsOneWidget);
    await tap(tester, 'Skip tour');
    await flush(tester);
    expect(settings.get('has_seen_tour'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Real Home provides all four spotlight targets after loading', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const MainScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final message in [
      "Log how you're feeling",
      'Keep a private journal',
      'Talk to your provider',
      'Get help when you need it',
    ]) {
      expect(find.text(message), findsOneWidget);
      await tap(tester, 'Next');
    }
    expect(find.text("You're all set"), findsOneWidget);
    await tap(tester, 'Done');
    await flush(tester);
    expect(settings.get('has_seen_tour'), isTrue);
  });
}

class _TourFontManifest implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      'test-fonts/Outfit-$weight.ttf',
  ];

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

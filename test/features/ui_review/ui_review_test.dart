import 'dart:io';
import 'dart:ui' as ui;
import 'package:cozy_health/utils/screen_util.dart';
import 'package:flutter/foundation.dart';
import 'package:cozy_health/features/community/presentation/widgets/community_groups.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cozy_health/core/data/demo_mode.dart';
import 'package:cozy_health/core/data/placeholder_data.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/widgets/mood_artwork.dart';
import 'package:cozy_health/core/widgets/wellness_sheet.dart';
import 'package:cozy_health/core/models/journal_entry.dart';
import 'package:cozy_health/core/models/app_notification.dart';
import 'package:cozy_health/core/models/saved_article.dart';
import 'package:cozy_health/core/models/quiz_attempt.dart';
import 'package:cozy_health/core/models/chat_message.dart';
import 'package:cozy_health/core/models/chat_conversation.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/theme/app_colors.dart';
import 'package:cozy_health/core/widgets/app_pressable.dart';
import 'package:cozy_health/features/content/presentation/widgets/recommended_article_grid.dart';
import 'package:cozy_health/core/widgets/mood_category_grid.dart';
import 'package:cozy_health/core/theme/cozy_colors.dart';
import 'package:cozy_health/features/home/presentation/widgets/home_design_widgets.dart';
import 'package:cozy_health/features/mood_check_in/presentation/mood_recording_controller.dart';
import '../../support/mood_recording_fakes.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/features/home/presentation/screens/home_screen.dart';
import 'package:cozy_health/features/home/presentation/widgets/cozy_calendar.dart';
import 'package:cozy_health/features/home/presentation/screens/main_screen.dart';
import 'package:cozy_health/core/widgets/bottom_navigation_bar.dart';
import 'package:cozy_health/features/crisis/presentation/widgets/crisis_fab.dart';
import 'package:cozy_health/features/crisis/services/crisis_detector.dart';
import 'package:cozy_health/features/activity/presentation/screens/activity_screens.dart';
import 'package:cozy_health/features/community/presentation/screens/community_hub_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/post_detail_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/create_post_screen.dart';
import 'package:cozy_health/features/community/presentation/screens/comments_screen.dart';
import 'package:cozy_health/features/journal/presentation/screens/journal_screen.dart';
import 'package:cozy_health/features/mood_check_in/presentation/screens/mood_feeling_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_selection_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_history_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/content_home_screen.dart';
import 'package:cozy_health/features/content/presentation/screens/article_detail_screen.dart';
import 'package:cozy_health/features/insights/presentation/screens/insights_home_screen.dart';
import 'package:cozy_health/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:cozy_health/features/notifications/presentation/screens/notification_detail_screen.dart';
import 'package:cozy_health/features/notifications/presentation/widgets/notification_permission_sheet.dart';
import '../../support/local_fonts.dart';
import '../../support/surface_capture.dart';
import '../../support/mood_review_capture.dart';
import 'package:cozy_health/features/settings/presentation/screens/settings_screen.dart';
import 'package:cozy_health/features/settings/presentation/screens/provider_hub_screen.dart';
import 'package:cozy_health/features/crisis/presentation/widgets/next_of_kin_panel.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_taking_screen.dart';
import 'implemented_activity_provider_review_test.dart' show ReviewArticles;
import 'package:cozy_health/features/settings/presentation/screens/privacy_settings_screen.dart';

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
    // The one-off screen guides save themselves as seen. Inside a widget test
    // that write never finishes and stalls every later one, so mark them here.
    await (await LocalDbService().settingsBox()).putAll({
      'guide_journal': true,
      'guide_provider': true,
    });
  });
  setUp(() => DemoMode.instance.enabled = true);
  tearDown(() => DemoMode.instance.enabled = false);
  tearDownAll(() async {
    await Hive.close();
    Hive.resetAdapters();
    await directory.delete(recursive: true);
    resetLocalTestFonts();
  });

  Future<void> mount(
    WidgetTester tester,
    Widget screen, {
    required bool dark,
    Size size = const Size(375, 667),
    double textScale = 1.6,
    bool contrast = false,
    int accent = 0,
    GoRoute? route,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation:
          route?.path.replaceAll(RegExp(r':[^/]+'), 'review-fixture') ??
          '/test',
      routes: [
        if (route == null)
          GoRoute(path: '/test', builder: (_, _) => screen)
        else
          GoRoute(path: route.path, builder: route.builder),
        for (final destination in {
          AppRouter.moodFeeling,
          AppRouter.moodHistory,
          AppRouter.moodDetail,
          AppRouter.quizSelection,
          AppRouter.journal,
          AppRouter.journalCompose,
          AppRouter.insights,
          AppRouter.createPost,
          AppRouter.notifications,
          AppRouter.notificationDetail,
          AppRouter.communityHub,
          AppRouter.contentSearch,
          AppRouter.crisisHub,
          AppRouter.crisisContact,
          AppRouter.breathing,
          AppRouter.grounding,
        })
          if (route?.path != destination)
            GoRoute(
              path: destination,
              builder: (_, state) =>
                  Scaffold(body: Text('destination:${state.uri}')),
            ),
      ],
    );
    addTearDown(router.dispose);
    var theme = AppTheme.withAccent(
      dark ? AppTheme.dark : AppTheme.light,
      AppColors.brandPalette[accent],
    );
    if (contrast) theme = AppTheme.highContrast(theme);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: theme,
        builder: (context, child) {
          ScreenUtil.init(context);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              highContrast: contrast,
              boldText: contrast,
              disableAnimations: true,
            ),
            child: RepaintBoundary(key: surfaceCaptureKey, child: child!),
          );
        },
        routerConfig: router,
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await captureSurface(
      tester,
      '${screen.runtimeType}_${dark ? 'dark' : 'light'}_${size.width.toInt()}x${size.height.toInt()}',
    );
  }

  for (final dark in [false, true]) {
    for (final MapEntry(key: name, value: create)
        in <String, Widget Function()>{
          'HomeScreen': () => const HomeScreen(),
          'ActivityScreen': () =>
              ActivityScreen(articlesRepository: ReviewArticles()),
          'CommunityHubScreen': () => const CommunityHubScreen(),
          'JournalScreen': () => const JournalScreen(),
        }.entries) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Tab layout $name dark=$dark scale=$scale', (tester) async {
          for (final size in const [
            Size(360, 640),
            Size(390, 844),
            Size(430, 932),
            Size(768, 1024),
            Size(1024, 768),
          ]) {
            await mount(
              tester,
              create(),
              dark: dark,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull, reason: '$name at $size');
            expect(find.byType(Scrollable), findsWidgets);
            await tester.pumpWidget(const SizedBox.shrink());
          }
        });
      }
    }
  }

  for (final dark in [false, true]) {
    testWidgets(
      'journal writing surface stays usable with keyboard and large text dark=$dark',
      (tester) async {
        final saved = <JournalEntry>[];
        final entry = JournalEntry(
          id: 'editor-polish',
          type: 'free',
          body: 'A quiet moment.',
          tags: ['Calm', 'Work'],
          wordCount: 3,
          createdAt: DateTime(2026, 11, 22),
          updatedAt: DateTime(2026, 11, 22),
        );
        await mount(
          tester,
          JournalEditorScreen(
            type: 'free',
            existing: entry,
            onSave: (value) async {
              saved.add(value);
              return false;
            },
          ),
          dark: dark,
          size: const Size(320, 700),
          textScale: 2,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump();
        final field = find.byKey(const ValueKey('journal-editor-body'));
        final input = tester.widget<TextField>(field);
        expect(input.style?.fontFamily, contains('Outfit'));
        expect(input.decoration?.hintStyle?.fontFamily, contains('Outfit'));
        expect(input.decoration?.focusedBorder, InputBorder.none);
        expect(input.decoration?.enabledBorder, InputBorder.none);
        expect(input.decoration?.filled, isFalse);
        const body =
            'Today I made room for a quiet moment and a few slow breaths.';
        await tester.enterText(field, body);
        await tester.pump();
        expect(find.text('2 tags'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pump();
        expect(saved.single.body, body);
        expect(saved.single.tags, ['Calm', 'Work']);
        expect(tester.widget<TextField>(field).controller?.text, body);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'main tabs load on first visit and retain inactive state without ticking',
    (tester) async {
      final settings = await LocalDbService().settingsBox();
      await tester.runAsync(() => settings.put('has_seen_tour', true));
      await mount(
        tester,
        const MainScreen(),
        dark: false,
        size: const Size(430, 932),
        textScale: 1,
      );
      await tester.pumpAndSettle();
      final providerBeforeVisit = find
          .byType(ProviderHubScreen, skipOffstage: false)
          .evaluate()
          .length;
      await tester.tap(find.text('Provider').last);
      await tester.pumpAndSettle();
      final providerState = tester.state(find.byType(ProviderHubScreen));
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      final retained = find.byType(ProviderHubScreen, skipOffstage: false);
      expect(tester.state(retained), same(providerState));
      final inactiveTicking = TickerMode.valuesOf(
        tester.element(retained),
      ).enabled;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(providerBeforeVisit, 0);
      expect(inactiveTicking, isFalse);
    },
  );

  testWidgets(
    'journal flags each match while prompting only once in cooldown',
    (tester) async {
      const detector = CrisisDetector();
      final original = List<JournalEntry>.of(DemoMode.instance.journals);
      detector.resetCooldown('journal');
      addTearDown(() {
        detector.resetCooldown('journal');
        DemoMode.instance.journals
          ..clear()
          ..addAll(original);
      });
      final bodies = [
        'Synthetic journal: I feel hopeless and worthless today.',
        'Synthetic journal: I still feel hopeless and worthless later today.',
        'Synthetic journal: I enjoyed a quiet walk in the park.',
      ];
      for (var index = 0; index < bodies.length; index++) {
        await mount(
          tester,
          const JournalScreen(openCompose: true),
          dark: false,
          size: const Size(390, 844),
          textScale: 1,
        );
        await tester.pumpAndSettle();
        final bodyField = find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Start writing...',
        );
        await tester.enterText(bodyField, bodies[index]);
        await tester.tap(find.text('Done'));
        // Saving waits for the support dialog to close; its busy indicator is
        // intentionally still animating underneath that dialog.
        for (var frame = 0; frame < 20; frame++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 100));
          if (index == 0 &&
              find.text('That sounds heavy.').evaluate().isNotEmpty) {
            break;
          }
          if (index > 0 && find.text('Done').evaluate().isNotEmpty) break;
        }
        if (index == 0) {
          expect(find.text('That sounds heavy.'), findsOneWidget);
          await tester.ensureVisible(find.text("I'm okay"));
          await tester.tap(find.text("I'm okay"));
          await tester.pumpAndSettle();
        } else {
          expect(find.text('That sounds heavy.'), findsNothing);
        }
        final saved = DemoMode.instance.journals.singleWhere(
          (entry) => entry.body == bodies[index],
        );
        expect(saved.isCrisisFlagged, index < 2);
        expect(saved.isDraft, isFalse);
        for (final retained in original) {
          expect(
            DemoMode.instance.journals.singleWhere(
              (row) => row.id == retained.id,
            ),
            same(retained),
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
  );

  for (final dark in [false, true]) {
    testWidgets('Journal list and entry use Outfit dark=$dark', (tester) async {
      final entry = DemoMode.instance.journals.first;
      for (final screen in <Widget>[
        const JournalScreen(),
        JournalEntryDetailScreen(entry: entry),
      ]) {
        await mount(tester, screen, dark: dark, textScale: 1);
        final body = find.text(entry.body).first;
        expect(
          tester.renderObject<RenderParagraph>(body).text.style?.fontFamily,
          contains('Outfit'),
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
    testWidgets('Journal layout and entry picker remain readable dark=$dark', (
      tester,
    ) async {
      final entry = PlaceholderData.journals().first;
      await tester.runAsync(
        () => LocalDbService().journalBox.put(entry.id, entry),
      );
      addTearDown(
        () =>
            tester.runAsync(() => LocalDbService().journalBox.delete(entry.id)),
      );
      await mount(tester, const JournalScreen(), dark: dark, textScale: 1);
      await captureSurface(
        tester,
        'journal-redesign-${dark ? 'dark' : 'light'}',
      );
      final compose = find.text('+ New entry');
      await tester.ensureVisible(compose);
      await tester.tap(compose);
      await tester.pumpAndSettle();
      expect(find.text('Start a journal entry'), findsOneWidget);
      await captureSurface(tester, 'journal-picker-${dark ? 'dark' : 'light'}');
      await tester.ensureVisible(find.text('Record a voice note'));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('wellness-sheet-close')));
      await tester.pumpAndSettle();
      expect(find.text('Start a journal entry'), findsNothing);
      await mount(tester, const JournalScreen(), dark: dark, textScale: 2);
      await tester.ensureVisible(compose);
      await tester.tap(compose);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Record a voice note'));
      expect(tester.takeException(), isNull);
      await captureSurface(
        tester,
        'journal-picker-large-${dark ? 'dark' : 'light'}',
      );
    });
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'mood artwork across saved surfaces dark=$dark scale=$scale',
        (tester) async {
          final originalMoods = List<MoodEntry>.of(DemoMode.instance.moods);
          addTearDown(() {
            DemoMode.instance.moods
              ..clear()
              ..addAll(originalMoods);
          });
          final date = DateTime(2026, 10, 22, 12);
          final entries = [
            MoodEntry(
              id: 'artwork-current',
              mood: 'angry',
              expressionSlug: 'angry-resentful',
              intensity: 7,
              triggers: ['Deadlines'],
              createdAt: date,
              updatedAt: date,
            ),
            MoodEntry(
              id: 'artwork-legacy',
              mood: 'calm',
              intensity: 5,
              createdAt: date,
              updatedAt: date,
            ),
          ];
          DemoMode.instance.moods
            ..clear()
            ..addAll(entries);
          final journal = JournalEntry(
            id: 'artwork-journal',
            type: 'free',
            body: 'I took a quiet moment after a busy day.',
            linkedMoodEntryId: entries.first.id,
            wordCount: 10,
            createdAt: date,
            updatedAt: date,
          );
          final surfaces = <String, Widget>{
            'history': const MoodHistoryScreen(),
            'detail': MoodDetailViewScreen(entry: entries.first),
            'legacy-detail': MoodDetailViewScreen(entry: entries.last),
            'calendar': Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: CozyCalendar(
                    entries: entries,
                    recentEntries: entries,
                    streak: 1,
                    weeklyCount: 2,
                    weeklyIntensityTotal: 12,
                    hasMoodToday: true,
                    onStreak: () {},
                    now: date,
                  ),
                ),
              ),
            ),
            'journal': JournalEntryDetailScreen(entry: journal),
            'home-insights': const InsightsScreen(),
          };
          for (final surface in surfaces.entries) {
            await mount(
              tester,
              surface.value,
              dark: dark,
              size: Size(scale == 1 ? 375 : 320, 812),
              textScale: scale,
            );
            if (surface.key == 'home-insights') {
              await tester.ensureVisible(find.text('Most common'));
            }
            await settleMoodReviewImages(tester, captureKey: surfaceCaptureKey);
            final artwork = tester
                .widgetList<MoodArtwork>(find.byType(MoodArtwork))
                .toList();
            final paths = tester
                .widgetList<Image>(find.byType(Image))
                .map((image) => (image.image as AssetImage).assetName)
                .toList();
            if (surface.key == 'legacy-detail') {
              expect(paths, isEmpty);
              expect(find.text('Calm'), findsOneWidget);
            } else if (surface.key == 'history') {
              // History lists moods in words; the check-in view shows the face.
              expect(paths, isEmpty);
            } else {
              expect(artwork, isNotEmpty, reason: surface.key);
              expect(
                paths,
                contains(
                  MoodArtwork.assetFor(
                    surface.key == 'home-insights' ? 'good' : 'angry',
                  ),
                ),
              );
            }
            if (surface.key == 'history' || surface.key == 'calendar') {
              if (surface.key == 'calendar') expect(paths, hasLength(1));
              expect(find.text('Resentful'), findsOneWidget);
              final calm = find.text('Calm');
              if (calm.evaluate().isEmpty) {
                await tester.scrollUntilVisible(calm, 160);
              }
              expect(calm, findsOneWidget, reason: surface.key);
            }
            if (surface.key == 'journal') {
              expect(
                find.text('Resentful | Intensity 4 out of 5'),
                findsOneWidget,
              );
            }
            if (scale == 1) {
              await captureMoodReview(
                tester,
                'artwork-${dark ? 'dark' : 'light'}-${surface.key}',
                captureKey: surfaceCaptureKey,
              );
            }
            expect(tester.takeException(), isNull, reason: surface.key);
            await tester.pumpWidget(const SizedBox.shrink());
          }
        },
      );
    }
  }

  for (final dark in [false, true]) {
    for (final (screen, hasAppBar) in <(Widget, bool)>[
      (const JournalScreen(), true),
      (const NextOfKinPanel(), true),
      (const PrivacySettingsScreen(), true),
      (const QuizTakingScreen(extra: {}), false),
    ]) {
      testWidgets('Canvas seam ${screen.runtimeType} dark=$dark', (
        tester,
      ) async {
        tester.view.padding = const FakeViewPadding(top: 32);
        tester.view.viewPadding = const FakeViewPadding(top: 32);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        await mount(tester, screen, dark: dark, textScale: 1);
        final boundaryFinder = find.byKey(surfaceCaptureKey);
        final bar = find.byType(AppBar);
        expect(bar, hasAppBar ? findsOneWidget : findsNothing);
        final canvas = tester
            .element(boundaryFinder)
            .cozyColors
            .wellness
            .canvas(dark ? Brightness.dark : Brightness.light, false);
        final origin = tester.getTopLeft(boundaryFinder);
        final headerY = hasAppBar
            ? (tester.getBottomLeft(bar).dy - origin.dy - 3).floor()
            : 48;
        final pixels = await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            boundaryFinder,
          );
          final image = await boundary.toImage();
          try {
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            return [
              for (final y in [8, headerY])
                data.getUint32((image.width * y + 8) * 4),
            ];
          } finally {
            image.dispose();
          }
        });
        final expected = ((canvas.toARGB32() & 0xFFFFFF) << 8) | 0xFF;
        expect(pixels, [expected, expected]);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('Main shell paints the top safe inset on dark=$dark', (
      tester,
    ) async {
      final settings = await LocalDbService().settingsBox();
      // The tour and the one-off screen guides would shade the pixel read here.
      await tester.runAsync(
        () => settings.putAll({
          'has_seen_tour': true,
          'guide_journal': true,
          'guide_provider': true,
        }),
      );
      tester.view.padding = const FakeViewPadding(top: 32);
      tester.view.viewPadding = const FakeViewPadding(top: 32);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await mount(tester, const MainScreen(), dark: dark);
      final canvas = tester
          .element(find.byType(MainScreen))
          .cozyColors
          .wellness
          .canvas(dark ? Brightness.dark : Brightness.light, false);
      final pixel = await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(surfaceCaptureKey),
        );
        final image = await boundary.toImage();
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return data.getUint32((image.width * 8 + 8) * 4);
        } finally {
          image.dispose();
        }
      });
      expect(pixel, ((canvas.toARGB32() & 0xFFFFFF) << 8) | 0xFF);
    });
  }

  testWidgets(
    'The floating tab bar clears each tab and keeps the Provider composer steady',
    (tester) async {
      final settings = await LocalDbService().settingsBox();
      await tester.runAsync(() async {
        await settings.put('has_seen_tour', true);
        await settings.put('provider_conversations_v1', {
          'threads': [
            {'id': 1, 'name': 'Dr. Avery'},
          ],
          'messages': {'1': <Map<String, dynamic>>[]},
        });
      });
      addTearDown(() => settings.delete('provider_conversations_v1'));
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewInsets);
      await mount(
        tester,
        const MainScreen(),
        dark: false,
        // Leave room for the test engine's wider fallback font.
        size: const Size(580, 780),
        textScale: 1,
      );

      final navigation = find.byType(CustomBottomNavigationBar);
      final barItem = find.descendant(
        of: navigation,
        matching: find.text('Home'),
      );
      final input = find.byKey(const ValueKey('provider-message-input'));
      final lens = find.byKey(const ValueKey('tab-highlight'));
      expect(barItem, findsOneWidget);
      expect(
        tester.widget<AnimatedPositionedDirectional>(lens).duration,
        Duration.zero,
      );
      final initialLensStart = tester.getRect(lens).left;
      final nav = tester.widget<CustomBottomNavigationBar>(navigation);
      expect(
        tester
            .widget<AppPressable>(
              find.descendant(
                of: find.byKey(nav.providerTourKey!),
                matching: find.byType(AppPressable),
              ),
            )
            .label,
        'Provider',
      );

      Future<void> select(String label) async {
        await tester.tap(
          find.descendant(of: navigation, matching: find.text(label)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
      }

      final tabScroll = find
          .descendant(
            of: find.byKey(const ValueKey('main-tab-content')),
            matching: find.byType(Scrollable),
          )
          .first;
      const openingInsets = [
        1.0,
        8.0,
        16.0,
        24.0,
        64.0,
        109.0,
        110.0,
        111.0,
        160.0,
        240.0,
        320.0,
      ];
      final barRect = tester.getRect(navigation);

      var inChat = false;
      Future<void> setKeyboardInset(double inset) async {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        tester.view.padding = FakeViewPadding(
          bottom: inset < 24 ? 24 - inset : 0,
        );
        await tester.pumpAndSettle();
        // The floating bar leaves the screen while the keyboard is up, and
        // returns to the same place.
        if (inset == 0 && !inChat) {
          expect(tester.getRect(navigation), barRect);
          expect(barItem.hitTestable(), findsOneWidget);
        } else if (inset > 0) {
          expect(barItem.hitTestable(), findsNothing, reason: 'inset $inset');
        }
        expect(tester.takeException(), isNull, reason: 'inset $inset');
      }

      Future<void> checkTabKeyboardGeometry(String label) async {
        final position = tester.state<ScrollableState>(tabScroll).position;
        position.jumpTo(0);
        await tester.pumpAndSettle();
        final origin = tester.getTopLeft(tabScroll);
        for (final inset in [
          ...openingInsets,
          ...openingInsets.reversed.skip(1),
          0.0,
        ]) {
          await setKeyboardInset(inset);
          expect(
            tester.getTopLeft(tabScroll),
            origin,
            reason: '$label at $inset',
          );
          expect(position.pixels, 0, reason: '$label at $inset');
        }
      }

      Future<void> checkEnd(Finder target) async {
        final position = tester.state<ScrollableState>(tabScroll).position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        final end = tester.getRect(target);
        expect(end.top, greaterThanOrEqualTo(0));
        expect(end.bottom, lessThanOrEqualTo(tester.getTopLeft(navigation).dy));
        expect(target.hitTestable(), findsOneWidget);
      }

      await checkEnd(find.text('Small steps. Your pace. Your cozy space.'));
      await checkTabKeyboardGeometry('Home');
      await select('Activity');
      expect(tester.getRect(lens).left, greaterThan(initialLensStart));
      expect(
        tester
            .widget<AppPressable>(find.widgetWithText(AppPressable, 'Activity'))
            .selected,
        isTrue,
      );
      await checkEnd(
        find
            .descendant(
              of: find.byType(RecommendedArticles),
              matching: find.byType(Text),
            )
            .last,
      );
      await checkTabKeyboardGeometry('Activity');

      await select('Provider');
      inChat = true;
      final send = find.byKey(const ValueKey('provider-send'));
      final closedComposerBottom = tester.getBottomLeft(send).dy;
      // An open chat has no tab bar; Send stays on screen.
      expect(navigation, findsNothing);
      expect(closedComposerBottom, lessThanOrEqualTo(780));
      await tester.enterText(input, 'A draft to keep');
      var previousBottom = closedComposerBottom;
      final openingPositions = <double>[closedComposerBottom];
      for (final inset in openingInsets) {
        await setKeyboardInset(inset);
        final currentBottom = tester.getBottomLeft(send).dy;
        expect(
          currentBottom,
          lessThanOrEqualTo(previousBottom + 0.01),
          reason: 'Provider at inset $inset',
        );
        expect(currentBottom, lessThanOrEqualTo(780 - inset));
        expect(send.hitTestable(), findsOneWidget);
        expect(
          tester.widget<TextField>(input).controller?.text,
          'A draft to keep',
        );
        openingPositions.add(currentBottom);
        previousBottom = currentBottom;
      }
      expect(previousBottom, lessThan(closedComposerBottom));
      tester.testTextInput.hide();
      for (final inset in [...openingInsets.reversed.skip(1), 0.0]) {
        await setKeyboardInset(inset);
        final currentBottom = tester.getBottomLeft(send).dy;
        expect(
          currentBottom,
          greaterThanOrEqualTo(previousBottom - 0.01),
          reason: 'Provider while closing at inset $inset',
        );
        expect(send.hitTestable(), findsOneWidget);
        previousBottom = currentBottom;
      }
      final restoredComposerBottom = tester.getBottomLeft(send).dy;
      // An open chat has no tab bar; Send stays on screen.
      expect(navigation, findsNothing);
      expect(restoredComposerBottom, lessThanOrEqualTo(780));
      expect(restoredComposerBottom, closeTo(closedComposerBottom, 0.01));
      debugPrint(
        'Provider Send bottom for insets [0, ${openingInsets.join(', ')}]: '
        '$openingPositions; restored: $restoredComposerBottom',
      );

      await tester.tap(find.byType(BackButton));
      inChat = false;
      await tester.pumpAndSettle();
      await select('Community');
      await checkEnd(
        find.text(
          'Share only what feels comfortable. Respect each other’s privacy. Use a post’s options to report a concern.',
        ),
      );
      await checkTabKeyboardGeometry('Community');
      await select('Journal');
      await checkTabKeyboardGeometry('Journal');
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      if (bool.fromEnvironment('FLUTTER_GLASS_NAV')) TargetPlatform.android,
    }),
  );

  testWidgets(
    'Flutter navigation respects the build switch and opaque fallbacks',
    (tester) async {
      Future<void> expectMaterial({
        double scale = 1,
        bool contrast = false,
        double width = 580,
        required bool glass,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(
                highContrast: contrast,
                textScaler: TextScaler.linear(scale),
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: width,
                  child: CustomBottomNavigationBar(
                    currentIndex: 0,
                    onTap: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(BackdropFilter),
          glass ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const ValueKey('cozy-glass-selection-lens')),
          glass ? findsOneWidget : findsNothing,
        );
        expect(find.text('Home').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await expectMaterial(
        glass: const bool.hasEnvironment('FLUTTER_GLASS_NAV')
            ? const bool.fromEnvironment('FLUTTER_GLASS_NAV')
            : defaultTargetPlatform == TargetPlatform.iOS,
      );
      await expectMaterial(glass: false, contrast: true);
      await expectMaterial(glass: false, scale: 1.5);
      await expectMaterial(glass: false, width: 280);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  for (final size in [
    const Size(320, 568),
    const Size(667, 375),
    const Size(430, 932),
  ]) {
    for (final dark in [false, true]) {
      testWidgets(
        'Floating controls follow scroll direction: $size dark=$dark',
        (tester) async {
          final settings = await LocalDbService().settingsBox();
          await tester.runAsync(() => settings.put('has_seen_tour', true));
          await mount(tester, const MainScreen(), dark: dark, size: size);
          final nav = tester.widget<CustomBottomNavigationBar>(
            find.byType(CustomBottomNavigationBar),
          );
          for (final index in [0, 1, 2, 3, 4]) {
            nav.onTap(index);
            await tester.pump(const Duration(milliseconds: 500));
            final buttons = find.byType(FloatingActionButton);
            if (index == 2) {
              expect(find.byType(ProviderHubScreen), findsOneWidget);
              final composer = find.byKey(
                const ValueKey('provider-message-input'),
              );
              expect(buttons, findsOneWidget);
              if (composer.evaluate().isNotEmpty) {
                expect(
                  tester
                      .getRect(
                        find.byKey(const ValueKey('quick-actions-control')),
                      )
                      .overlaps(tester.getRect(composer)),
                  isFalse,
                  reason: 'Provider composer must remain clear of overlays',
                );
              }
              final page = tester.getRect(
                find.byKey(const ValueKey('main-tab-content')),
              );
              final navigation = tester.getRect(
                find.byType(CustomBottomNavigationBar),
              );
              // The page runs on behind the floating bar.
              expect(page.bottom, greaterThan(navigation.top));
              expect(tester.takeException(), isNull, reason: 'Provider tab');
              continue;
            }
            expect(buttons, findsOneWidget);
            expect(
              find.byKey(const ValueKey('quick-actions-control')),
              findsOneWidget,
            );
            final crisis = tester.getRect(find.byType(CrisisFab));
            final quick = tester.getRect(
              find.byKey(const ValueKey('quick-actions-control')),
            );
            final page = tester.getRect(
              find.byKey(const ValueKey('main-tab-content')),
            );
            final navigation = tester.getRect(
              find.byType(CustomBottomNavigationBar),
            );
            final action = find.byKey(const ValueKey('quick-actions-control'));
            expect(crisis.size, const Size(48, 48));
            expect(quick.size, const Size(48, 48));
            expect(find.text('Actions'), findsNothing);
            expect(
              find.descendant(
                of: action,
                matching: find.byIcon(Icons.grid_view_rounded),
              ),
              findsOneWidget,
            );
            expect(quick.top - crisis.bottom, 16);
            expect(quick.right, crisis.right);
            expect(quick.bottom, lessThan(navigation.top));
            final viewport = tester.getRect(
              find.byKey(const ValueKey('main-tab-viewport')),
            );
            expect(viewport, page);
            // The page runs on behind the floating bar.
            expect(viewport.bottom, greaterThan(navigation.top));
            expect(viewport.contains(crisis.center), isTrue);
            expect(viewport.contains(quick.center), isTrue);
            if (index == 0) {
              final drag = await tester.startGesture(viewport.center);
              await drag.moveBy(const Offset(0, -55));
              await tester.pump();
              await drag.moveBy(const Offset(0, -45));
              await tester.pump();
              await tester.pump();
              expect(action, findsNothing);
              expect(tester.getRect(find.byType(CrisisFab)), crisis);
              await drag.moveBy(const Offset(0, 40));
              await tester.pump();
              await tester.pump();
              expect(action.hitTestable(), findsOneWidget);
              await drag.up();
              await tester.pump(const Duration(seconds: 1));
              await tester.pump();
            }
            expect(tester.takeException(), isNull, reason: 'Tab $index');
          }
          await tester.tap(find.byKey(const ValueKey('quick-actions-control')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byKey(const ValueKey('quick-mood')), findsOneWidget);
          await tester.ensureVisible(find.text('Write an entry'));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.text('Write an entry'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(
            find.text('destination:${AppRouter.journalCompose}'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          GoRouter.of(
            tester.element(
              find.text('destination:${AppRouter.journalCompose}'),
            ),
          ).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.longPress(
            find.byKey(const ValueKey('quick-actions-control')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(
            find.text('destination:${AppRouter.crisisContact}'),
            findsOneWidget,
          );
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }

  testWidgets('Crisis tap and long press restore support and calm routes', (
    tester,
  ) async {
    await mount(
      tester,
      const Scaffold(body: Center(child: CrisisFab())),
      dark: false,
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('destination:${AppRouter.crisisContact}'), findsOneWidget);
    GoRouter.of(
      tester.element(find.text('destination:${AppRouter.crisisContact}')),
    ).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.longPress(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('I need a moment.'), findsOneWidget);
    await tester.tap(find.text('Ground'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('destination:${AppRouter.grounding}'), findsOneWidget);
    expect(find.text('I need a moment.'), findsNothing);
  });

  for (final route
      in AppRouter.router.configuration.routes.whereType<GoRoute>()) {
    if (route.builder == null ||
        {AppRouter.splash, AppRouter.preparingCozy}.contains(route.path)) {
      continue;
    }
    for (final variant in ['standard', 'large-dark', 'landscape']) {
      testWidgets('Route review ${route.path} $variant', (tester) async {
        await mount(
          tester,
          const SizedBox.shrink(),
          route: route,
          dark: variant == 'large-dark',
          size: variant == 'landscape'
              ? const Size(667, 375)
              : const Size(320, 667),
          textScale: variant == 'standard' ? 1 : 2,
        );
        expect(find.byType(ErrorWidget), findsNothing, reason: route.path);
        expect(tester.takeException(), isNull, reason: route.path);
        await captureSurface(tester, 'route-${route.path}-$variant');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  final screens = <String, Widget Function()>{
    'Settings': () => const SettingsScreen(),
    'Home': () => const HomeScreen(),
    'Activity': () => const ActivityScreen(),
    'Community': () => const CommunityHubScreen(),
    'Journal': () => const JournalScreen(),
    'Mood Check-In': () => const MoodFeelingScreen(initialMood: 'calm'),
    'Quiz': () => const QuizSelectionScreen(),
    'Content': () => const ContentHomeScreen(),
    'Insights': () => const InsightsHomeScreen(),
    'Notifications': () => const NotificationsScreen(),
    'Post Detail': () => PostDetailScreen(post: PlaceholderData.posts().first),
    'Create Post': () => const CreatePostScreen(),
    'Comments': () => CommentsScreen(post: PlaceholderData.posts().first),
    'Content Detail': () =>
        ArticleDetailScreen(extra: PlaceholderData.articles().first),
    'Journal Detail': () =>
        JournalEntryDetailScreen(entry: PlaceholderData.journals().first),
    'Notification Detail': () => NotificationDetailScreen(
      notification: PlaceholderData.notifications().first,
    ),
  };
  for (final dark in [false, true]) {
    testWidgets('Reminder permission choices remain usable, dark=$dark', (
      tester,
    ) async {
      await mount(
        tester,
        const Scaffold(body: NotificationPermissionSheet()),
        dark: dark,
        size: const Size(375, 812),
        textScale: 1,
      );
      await captureSurface(
        tester,
        'reminder_permission_${dark ? 'dark' : 'light'}',
      );
      final choice = find.byKey(const ValueKey('reminder-affirmation'));
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      expect(tester.widget<WellnessSheetOption>(choice).selected, isTrue);
      expect(tester.takeException(), isNull);
    });
    testWidgets('Community groups have a separate readable view, dark=$dark', (
      tester,
    ) async {
      await mount(tester, const CommunityHubScreen(), dark: dark, textScale: 1);
      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      expect(find.byType(CommunityGroups), findsOneWidget);
      expect(find.text('Create a post'), findsNothing);
      expect(find.text('Create new group'), findsNothing);
      await captureSurface(
        tester,
        'community_groups_${dark ? 'dark' : 'light'}',
      );
      await tester.tap(find.text('Posts'));
      await tester.pumpAndSettle();
      expect(find.text('Share something…'), findsOneWidget);
      expect(find.text('Create a post'), findsOneWidget);
      expect(find.byType(CommunityGroups), findsNothing);
      expect(tester.takeException(), isNull);
    });
    testWidgets('Home cards remain defined after scrolling, dark=$dark', (
      tester,
    ) async {
      await mount(
        tester,
        const HomeScreen(),
        dark: dark,
        size: const Size(390, 844),
      );
      await tester.ensureVisible(find.text('Your journal'));
      await tester.pump(const Duration(milliseconds: 300));
      final cards = find.descendant(
        of: find.byType(HomeFeatureCards),
        matching: find.byType(HomeDesignCard),
      );
      expect(cards, findsNWidgets(2));
      for (final element in cards.evaluate()) {
        final card = find.byWidget(element.widget);
        final container = tester.widget<Container>(
          find.descendant(of: card, matching: find.byType(Container)).first,
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.border, isNotNull);
        expect(decoration.color, Theme.of(element).colorScheme.surface);
        expect(decoration.borderRadius, isNotNull);
      }
      await tester.ensureVisible(find.text('Well-being check'));
      expect(find.text('Start journaling →'), findsOneWidget);
      expect(find.text('Take a quiz →'), findsOneWidget);
      await captureSurface(
        tester,
        'home_${dark ? 'dark' : 'light'}_lower_cards',
      );
      expect(tester.takeException(), isNull);
    });
    for (final contrast in [false, true]) {
      testWidgets(
        'Settings group surfaces and contrast borders survive scrolling, dark=$dark contrast=$contrast',
        (tester) async {
          await mount(
            tester,
            const SettingsScreen(),
            dark: dark,
            contrast: contrast,
            size: const Size(390, 844),
          );
          final theme = dark ? AppTheme.dark : AppTheme.light;
          for (final label in [
            'Next of kin',
            'Change password',
            'Cozy Challenges',
            'Privacy requests',
          ]) {
            final row = find.text(label);
            await tester.ensureVisible(row);
            await tester.pump(const Duration(milliseconds: 300));
            final materials = tester
                .widgetList<Material>(
                  find.ancestor(of: row, matching: find.byType(Material)),
                )
                .toList();
            expect(materials.first.color, Colors.transparent);
            final group = materials.firstWhere(
              (m) => m.shape is RoundedRectangleBorder,
            );
            expect(group.clipBehavior, Clip.antiAlias);
            expect(group.borderOnForeground, isTrue);
            final border = (group.shape! as RoundedRectangleBorder).side;
            if (contrast) {
              expect(border.style, BorderStyle.solid);
              expect(border.width, greaterThan(0));
              expect(
                border.color,
                AppTheme.highContrast(theme).colorScheme.outline,
              );
            } else {
              expect(border.style, BorderStyle.solid);
              expect(border.color, theme.colorScheme.outlineVariant);
            }
            await captureSurface(
              tester,
              'settings_${dark ? 'dark' : 'light'}_$label',
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets('Quiz History headings have readable contrast, dark=$dark', (
      tester,
    ) async {
      final box = LocalDbService().quizAttemptBox;
      await tester.runAsync(
        () => box.put(
          'history-title-review',
          QuizAttempt(
            id: 'history-title-review',
            quizId: 'legacy',
            quizSlug: 'legacy',
            quizTitle: 'Previous attempt',
            answers: const [],
            score: 0,
            interpretation: '',
            isCrisisFlagged: false,
            completedAt: DateTime(2026, 10, 10),
          ),
        ),
      );
      addTearDown(
        () => tester.runAsync(() => box.delete('history-title-review')),
      );
      await mount(tester, const QuizHistoryScreen(), dark: dark);
      final theme = dark ? AppTheme.dark : AppTheme.light;
      for (final title in ['Assessment history', 'Past attempts']) {
        final text = tester.widget<Text>(find.text(title));
        final style = DefaultTextStyle.of(
          tester.element(find.text(title)),
        ).style.merge(text.style);
        final luminance = style.color!.computeLuminance();
        final background = theme.scaffoldBackgroundColor.computeLuminance();
        final contrast = luminance > background
            ? (luminance + 0.05) / (background + 0.05)
            : (background + 0.05) / (luminance + 0.05);
        expect(contrast, greaterThanOrEqualTo(4.5), reason: title);
      }
      expect(tester.takeException(), isNull);
    });
    for (final item in screens.entries) {
      testWidgets(
        '${item.key} renders on a small phone with large text, dark=$dark',
        (tester) async {
          await mount(tester, item.value(), dark: dark);
          expect(tester.takeException(), isNull);
          expect(find.byType(Scrollable), findsWidgets);
        },
      );
      testWidgets('${item.key} renders in landscape, dark=$dark', (
        tester,
      ) async {
        await mount(
          tester,
          item.value(),
          dark: dark,
          size: const Size(667, 375),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final dark in [false, true]) {
    for (var accent = 0; accent < 4; accent++) {
      for (final contrast in [false, true]) {
        final name =
            '${dark ? 'dark' : 'light'}-${['blue', 'green', 'orange', 'yellow'][accent]}-${contrast ? 'contrast' : 'standard'}';
        testWidgets('approved Home and Feeling design $name', (tester) async {
          final now = DateTime.now();
          final original = List<MoodEntry>.of(DemoMode.instance.moods);
          addTearDown(() {
            DemoMode.instance.moods
              ..clear()
              ..addAll(original);
          });
          DemoMode.instance.moods
            ..clear()
            ..addAll([
              for (var i = 0; i < 7; i++)
                if (i != 3)
                  MoodEntry(
                    id: 'design-$i',
                    mood: MoodCategoryGrid.moods[i % 6],
                    intensity: 6,
                    createdAt: DateTime(now.year, now.month, now.day - i, 12),
                    updatedAt: now,
                  ),
            ]);
          await tester.runAsync(() async {
            await LocalDbService().userProfileBox.put(
              'design-review',
              UserProfile(
                id: 'design-review',
                name: 'Amara Okafor',
                email: 'preview@example.invalid',
                updatedAt: now,
              ),
            );
          });
          addTearDown(() async {
            await LocalDbService().userProfileBox.delete('design-review');
          });
          for (final height in [812.0, 1900.0]) {
            await mount(
              tester,
              const MainScreen(),
              dark: dark,
              accent: accent,
              contrast: contrast,
              size: Size(375, height),
              textScale: 1,
            );
            expect(find.byType(MoodCategoryGrid), findsOneWidget);
            expect(find.text('How are you feeling today?'), findsOneWidget);
            expect(find.text('Your check-in rhythm'), findsOneWidget);
            expect(find.text('A little more you-time'), findsOneWidget);
            final homeContext = tester.element(find.byType(MoodCategoryGrid));
            final expectedFill = homeContext.cozyColors.wellness.accentPanel(
              Theme.of(homeContext).colorScheme,
            );
            for (final heading in [
              'How are you feeling today?',
              'Take a breathing break',
            ]) {
              final card = tester.widget<HomeDesignCard>(
                find
                    .ancestor(
                      of: find.text(heading),
                      matching: find.byType(HomeDesignCard),
                    )
                    .first,
              );
              expect(card.color, expectedFill);
            }
            expect(tester.takeException(), isNull);
            await captureMoodReview(
              tester,
              'home-balance-review-home-$name-${height == 812 ? 'viewport' : 'full'}',
              captureKey: surfaceCaptureKey,
            );
            await tester.pumpWidget(const SizedBox.shrink());
          }
          final flow = MoodRecordingController(
            initialMood: 'angry',
            drafts: MemoryMoodDrafts(),
            repository: MemoryMoodRepository(),
            wellness: MemoryMoodCatalog(),
            accountScope: () => 'design',
            accountChanges: const Stream.empty(),
          );
          addTearDown(flow.dispose);
          await mount(
            tester,
            MoodFeelingScreen(controller: flow, initialMood: 'angry'),
            dark: dark,
            accent: accent,
            contrast: contrast,
            size: const Size(375, 812),
            textScale: 1,
          );
          await tester.tap(
            find.byKey(
              const ValueKey('recording-hit-expressions-angry-resentful'),
            ),
          );
          await tester.pumpAndSettle();
          expect(flow.state.expression, 'angry-resentful');
          expect(find.text('12 feelings'), findsOneWidget);
          expect(
            tester
                .widgetList<Image>(find.byType(Image))
                .every((i) => i.color == null),
            isTrue,
          );
          await captureMoodReview(
            tester,
            'home-balance-review-feeling-$name',
            captureKey: surfaceCaptureKey,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
    testWidgets('approved Home and Feeling large text dark=$dark', (
      tester,
    ) async {
      await tester.runAsync(
        () => LocalDbService().userProfileBox.put(
          'long-design-name',
          UserProfile(
            id: 'long-design-name',
            name: 'Oluwafunmilayomorenikeji Okafor',
            email: 'preview@example.invalid',
            updatedAt: DateTime.now(),
          ),
        ),
      );
      addTearDown(
        () => LocalDbService().userProfileBox.delete('long-design-name'),
      );
      await mount(
        tester,
        const MainScreen(),
        dark: dark,
        contrast: true,
        accent: 3,
        size: const Size(320, 812),
        textScale: 2,
      );
      await captureMoodReview(
        tester,
        'home-balance-review-home-large-${dark ? 'dark' : 'light'}-top',
        captureKey: surfaceCaptureKey,
      );
      var captureIndex = 0;
      for (final label in [
        'Happy',
        'Your check-in rhythm',
        'Take a quiz →',
        'Small steps. Your pace. Your cozy space.',
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await captureMoodReview(
          tester,
          'home-balance-review-home-large-${dark ? 'dark' : 'light'}-${['moods', 'middle', 'features', 'bottom'][captureIndex++]}',
          captureKey: surfaceCaptureKey,
        );
      }
      await captureMoodReview(
        tester,
        'home-balance-review-home-large-${dark ? 'dark' : 'light'}',
        captureKey: surfaceCaptureKey,
      );
      final homeScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(HomeScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      homeScroll.position.jumpTo(homeScroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(find.text('Small steps. Your pace. Your cozy space.'))
            .bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(CrisisFab)).top),
      );
      await captureMoodReview(
        tester,
        [
          'home-balance-review-footer-clearance',
          dark ? 'dark' : 'light',
        ].join('-'),
        captureKey: surfaceCaptureKey,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      final flow = MoodRecordingController(
        initialMood: 'angry',
        drafts: MemoryMoodDrafts(),
        repository: MemoryMoodRepository(),
        wellness: MemoryMoodCatalog(),
        accountScope: () => 'design',
        accountChanges: const Stream.empty(),
      );
      addTearDown(flow.dispose);
      await mount(
        tester,
        MoodFeelingScreen(controller: flow),
        dark: dark,
        contrast: true,
        accent: 3,
        size: const Size(320, 812),
        textScale: 2,
      );
      await captureMoodReview(
        tester,
        'home-balance-review-feeling-large-${dark ? 'dark' : 'light'}-top',
        captureKey: surfaceCaptureKey,
      );
      await tester.ensureVisible(
        find.byKey(
          const ValueKey('recording-hit-expressions-angry-aggressive'),
        ),
      );
      await tester.tap(
        find.byKey(
          const ValueKey('recording-hit-expressions-angry-aggressive'),
        ),
      );
      await tester.pumpAndSettle();
      expect(flow.state.expression, 'angry-aggressive');
      final selectedRect = tester.getRect(
        find.byKey(
          const ValueKey('recording-hit-expressions-angry-aggressive'),
        ),
      );
      final footerRect = tester.getRect(
        find.byKey(const ValueKey('feeling-selection-summary')),
      );
      expect(selectedRect.bottom, lessThanOrEqualTo(footerRect.top));
      await captureMoodReview(
        tester,
        'home-balance-review-feeling-large-${dark ? 'dark' : 'light'}',
        captureKey: surfaceCaptureKey,
      );
      expect(tester.takeException(), isNull);
      // Detach live profile/preferences consumers before closing the fixture DB.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }

  testWidgets('capture production Home with the reference mood selector', (
    tester,
  ) async {
    await mount(
      tester,
      const HomeScreen(),
      dark: false,
      size: const Size(375, 812),
      textScale: 1,
    );
    // A single-screen run must await decoding instead of relying on image
    // caches warmed by earlier UI tests.
    final imageProviders = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .toList();
    final screenContext = tester.element(find.byType(HomeScreen));
    await tester.runAsync(
      () => Future.wait([
        for (final provider in imageProviders)
          precacheImage(provider, screenContext),
      ]),
    );
    await captureMoodReview(
      tester,
      'home-screen',
      captureKey: surfaceCaptureKey,
    );
  });

  testWidgets('Home chips scroll to Happy and carry the selected mood', (
    tester,
  ) async {
    await mount(tester, const HomeScreen(), dark: true);
    await tester.ensureVisible(find.text('Happy'));
    await tester.tap(find.text('Happy'));
    await tester.pumpAndSettle();
    expect(
      find.text('destination:${AppRouter.moodFeeling}?mood=happy'),
      findsOneWidget,
    );
  });
  testWidgets('Community header create menu stays accessible', (tester) async {
    await mount(tester, const CommunityHubScreen(), dark: true);
    expect(find.text('Create new group'), findsNothing);
    await tester.ensureVisible(find.text('Create a post'));
    await tester.tap(find.text('Create a post'));
    await tester.pumpAndSettle();
    expect(find.text('destination:${AppRouter.createPost}'), findsOneWidget);
  });
  testWidgets(
    'Journal swipe delete can be undone without changing real records',
    (tester) async {
      final count = DemoMode.instance.journals.length;
      final entry = DemoMode.instance.journals.first;
      await mount(tester, const JournalScreen(), dark: true);
      await tester.ensureVisible(find.byKey(ValueKey(entry.id)));
      await tester.drag(find.byKey(ValueKey(entry.id)), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(DemoMode.instance.journals.length, count - 1);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(
        DemoMode.instance.journals.map((row) => row.id),
        contains(entry.id),
      );
    },
  );
  testWidgets('Post Detail like toggles and new comments join its thread', (
    tester,
  ) async {
    final post = PlaceholderData.posts().first;
    final likes = post['likes'] as int;
    await mount(tester, PostDetailScreen(post: post), dark: true);
    final like = find.byIcon(Icons.favorite_border).first;
    await tester.ensureVisible(like);
    await tester.tap(like);
    await tester.pump();
    expect(post['likes'], likes + 1);
    expect(post['isLiked'], true);
    await tester.enterText(find.byType(TextField), 'Thank you for sharing.');
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pumpAndSettle();
    expect(post['comments'], greaterThan(0));
    expect(find.byType(TextField), findsOneWidget);
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cozy_health/core/api/api_client.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/core/services/guest_session_service.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/token_storage.dart';
import 'package:cozy_health/core/theme/app_colors.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/app_pressable.dart';
import 'package:cozy_health/features/auth/data/auth_service.dart';
import 'package:cozy_health/features/home/presentation/screens/main_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/sync_account_lifecycle_test.dart' show LifecycleAdapter;
import '../../support/local_fonts.dart';
import '../../support/mobile_sync_contract.dart';
import '../../support/repository_fixture.dart';

class _DashboardAdapter extends LifecycleAdapter {
  bool failDashboard = true;
  int dashboardRequests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path != '/dashboard') {
      return super.fetch(options, stream, cancelFuture);
    }
    dashboardRequests++;
    return ResponseBody.fromString(
      jsonEncode({
        'data': failDashboard ? null : {'account_id': '42', 'streak_days': 0},
      }),
      failDashboard ? 500 : 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final local = LocalDbService();
  final fixture = RepositoryFixture<MoodEntry>(
    LocalDbService.moodBoxName,
    MoodEntryAdapter(),
  );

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
    await TokenStorage().clearToken();
    await local.activateAccount('42', email: 'synthetic@example.test');
    await local.clearAllUserData();
    await GuestSessionService().enterGuestSession();
    await local.clearAllUserData();
    // The first-run tour would cover Home; it has its own tests.
    await (await local.settingsBox()).put('has_seen_tour', true);
  });

  tearDownAll(() async {
    await local.waitForSyncIdle();
    resetLocalTestFonts();
    await fixture.close();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 25));
    }
    await tester.pumpAndSettle();
  }

  Future<void> mount(
    WidgetTester tester,
    GlobalKey boundary, {
    required bool dark,
    required double width,
    double scale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final router = GoRouter(
      initialLocation: AppRouter.home,
      routes: [
        GoRoute(path: AppRouter.home, builder: (_, _) => const MainScreen()),
        GoRoute(
          path: AppRouter.insights,
          builder: (_, _) => Scaffold(
            appBar: AppBar(),
            body: const Text('Insights destination'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    final base = AppTheme.withAccent(
      dark ? AppTheme.dark : AppTheme.light,
      AppColors.warmOrange,
    );
    final theme = base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: 'Outfit'),
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: theme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            padding: const EdgeInsets.only(top: 44, bottom: 34),
            viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
            disableAnimations: true,
          ),
          child: RepaintBoundary(key: boundary, child: child!),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> capture(
    WidgetTester tester,
    GlobalKey boundary,
    String name,
  ) async {
    const destination = String.fromEnvironment('HOME_REVIEW_CAPTURE_DIR');
    if (destination.isEmpty) return;
    await tester.runAsync(() async {
      final box =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(destination).create(recursive: true);
      await File(
        '$destination/$name.png',
      ).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester);
    debugDefaultTargetPlatformOverride = null;
  }

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('Home refresh retry is inline and clears on success ($mode)', (
      tester,
    ) async {
      final adapter = _DashboardAdapter();
      ApiClient().transportForTesting = adapter;
      await tester.runAsync(() async {
        await local.clearAllUserData();
        await AuthService().register(
          firstname: 'Synthetic',
          lastname: 'user',
          email: 'synthetic@example.test',
          password: 'FixturePassword123',
          confirmPassword: 'FixturePassword123',
        );
        final settings = await local.settingsBox();
        await settings.put('has_seen_tour', true);
        await local.waitForSyncIdle();
      });

      final boundary = GlobalKey();
      await mount(tester, boundary, dark: dark, width: 390);
      final status = find.text(
        "Couldn't refresh Home. Your saved moods are still available.",
      );
      final bell = find.byKey(const ValueKey('notification-bell'));
      final retry = find.text('Try again');
      expect(status, findsOneWidget);
      expect(bell.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(bell).dy,
        lessThan(tester.getTopLeft(status).dy),
      );
      expect(find.text("Let's try that again."), findsNothing);
      final initialRequests = adapter.dashboardRequests;
      expect(initialRequests, greaterThan(0));
      await capture(tester, boundary, 'refresh-error-$mode');

      await tester.tap(retry);
      await settle(tester);
      expect(status, findsOneWidget);
      expect(retry.hitTestable(), findsOneWidget);
      final failedRequests = adapter.dashboardRequests;
      expect(failedRequests, greaterThan(initialRequests));

      adapter.failDashboard = false;
      await tester.tap(retry);
      await settle(tester);
      expect(adapter.dashboardRequests, failedRequests + 1);
      expect(status, findsNothing);
      expect(find.text('How are you feeling today?'), findsOneWidget);
      await capture(tester, boundary, 'refresh-recovered-$mode');
      await unmount(tester);
    });

    for (final compact in [false, if (dark) true]) {
      final variant = compact ? '$mode-compact' : mode;
      testWidgets(
        'Home preserves rhythm action layout and Actions remains usable ($variant)',
        (tester) async {
          ApiClient().transportForTesting = _DashboardAdapter();
          await tester.runAsync(
            () => GuestSessionService().enterGuestSession(),
          );
          final boundary = GlobalKey();
          await mount(
            tester,
            boundary,
            dark: dark,
            width: compact ? 320 : 390,
            scale: compact ? 1.5 : 1,
          );
          final insight = find.byWidgetPredicate(
            (widget) =>
                widget is AppPressable && widget.label == 'View insights',
          );
          final moodLog = find.byWidgetPredicate(
            (widget) =>
                widget is AppPressable && widget.label == 'View mood log',
          );
          final actions = find.byKey(const ValueKey('quick-actions-control'));
          await Scrollable.ensureVisible(
            tester.element(insight),
            alignment: .25,
          );
          await tester.pumpAndSettle();
          final insightsRect = tester.getRect(insight);
          final moodLogRect = tester.getRect(moodLog);
          expect(insightsRect.height, greaterThanOrEqualTo(48));
          if (compact) {
            expect(insightsRect.top, greaterThanOrEqualTo(moodLogRect.bottom));
          } else {
            expect(insightsRect.top, closeTo(moodLogRect.top, 1));
            expect(insightsRect.left, greaterThanOrEqualTo(moodLogRect.right));
          }
          await capture(tester, boundary, 'rhythm-$variant');
          await tester.tap(insight);
          await tester.pumpAndSettle();
          expect(find.text('Insights destination'), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();

          await tester.tap(actions);
          await tester.pumpAndSettle();
          expect(find.text('What would you like to do?'), findsOneWidget);
          final breathing = find.byKey(const ValueKey('quick-breathing'));
          await tester.ensureVisible(breathing);
          await tester.pumpAndSettle();
          expect(breathing.hitTestable(), findsOneWidget);
          expect(tester.getRect(breathing).height, greaterThanOrEqualTo(48));
          await capture(tester, boundary, 'quick-actions-$variant');
          final close = find.byKey(const ValueKey('wellness-sheet-close'));
          await tester.tap(close);
          await tester.pumpAndSettle();
          expect(find.text('What would you like to do?'), findsNothing);
          expect(actions.hitTestable(), findsOneWidget);
          await unmount(tester);
        },
      );
    }
  }
}

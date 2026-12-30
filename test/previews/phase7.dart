// Draws the empty, loading, error, offline and blocking screens. Not part of
// the test run.
//   flutter test --no-pub --dart-define=COZY_ENVIRONMENT=development test/previews/phase7.dart
// Output: build/mood-selection-review/p7-*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cozy_health/core/services/feature_flags_service.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/services/network_status.dart';
import 'package:cozy_health/core/widgets/app_availability_gate.dart';
import 'package:cozy_health/core/widgets/friendly_error.dart';
import 'package:cozy_health/core/widgets/offline_status_banner.dart';
import 'package:cozy_health/core/widgets/session_expired_sheet.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:cozy_health/features/content/presentation/screens/daily_affirmation_screen.dart';
import 'package:cozy_health/utils/screen_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/local_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(
    () => installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    ),
  );

  Future<void> shot(WidgetTester tester, String name) async {
    // Not pumpAndSettle: skeletons never stop moving.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        'build/mood-selection-review/p7-$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    Future<BuildContext> open(
      WidgetTester tester,
      Widget home, {
      Widget Function(Widget child)? wrap,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late BuildContext at;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) {
              at = context;
              return home;
            },
          ),
        ],
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark : AppTheme.light,
            routerConfig: router,
            builder: (context, child) {
              ScreenUtil.init(context);
              return wrap?.call(child!) ?? child!;
            },
          ),
        ),
      );
      await tester.pump();
      return at;
    }

    for (final (name, min, maintenance) in [
      ('update', '2.0.0', false),
      ('maintenance', '1.0.0', true),
    ]) {
      testWidgets('$name $mode', (tester) async {
        final flags = FeatureFlagsService(
          fetch: () async => {
            'flags': <String, bool>{},
            'min_app_version': min,
            'latest_app_version': min,
            'maintenance_mode': maintenance,
          },
        );
        addTearDown(flags.dispose);
        await flags.refresh();
        await open(
          tester,
          const Scaffold(),
          wrap: (child) => AppAvailabilityGate(
            flags: flags,
            versionLoader: () async => '1.0.0',
            platform: TargetPlatform.iOS,
            loadSoftUpdateDismissedAt: () async => null,
            saveSoftUpdateDismissedAt: (_) async {},
            child: child,
          ),
        );
        await shot(tester, '$name-$mode');
      });
    }

    testWidgets('states $mode', (tester) async {
      await open(
        tester,
        const Scaffold(
          body: SafeArea(child: Center(child: FriendlyError())),
        ),
      );
      await shot(tester, 'loaderror-$mode');
      await open(tester, const Scaffold(body: ScreenSkeleton()));
      await shot(tester, 'loadpage-$mode');
      await open(tester, const Scaffold(body: SafeArea(child: ListSkeleton())));
      await shot(tester, 'loadlist-$mode');
      networkOffline.value = true;
      addTearDown(() => networkOffline.value = null);
      await open(
        tester,
        Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [OfflineStatusBanner(onRetry: () {})]),
            ),
          ),
        ),
      );
      await shot(tester, 'offline-$mode');
      await open(tester, const DailyAffirmationScreen());
      await shot(tester, 'affirmation-$mode');
      final context = await open(tester, const Scaffold());
      showSessionExpired(context, message: 'Please log in again to continue.');
      await shot(tester, 'session-$mode');
    });
  }
}

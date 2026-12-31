// Draws the streak screen and the ice breaking. Not part of the test run.
//   flutter test --no-pub --dart-define=COZY_ENVIRONMENT=development test/previews/streak.dart
// Output: build/mood-selection-review/st-*.png
import 'package:cozy_health/features/home/presentation/widgets/trophy_celebration.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:cozy_health/core/repositories/home_repository.dart';
import 'package:cozy_health/core/repositories/streak_repository.dart';
import 'package:cozy_health/core/services/streak_controller.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/features/home/presentation/screens/home_screen.dart';
import 'package:cozy_health/features/home/presentation/widgets/streak_screen_widgets.dart';
import 'package:cozy_health/features/settings/data/wellness_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/local_fonts.dart';
import '../support/mood_review_capture.dart';

class _Fixture extends HomeRepository {
  @override
  Future<Map<String, dynamic>?> getCachedStreak() async => null;
  @override
  Future<Map<String, dynamic>> fetchStreak() async => {
    'current_days': 14,
    'rest_days': 1,
    'earning_progress': 5,
    'local_date': '2026-12-30',
    'completed_dates': [
      for (var d = 16; d <= 30; d++)
        if (d != 25) '2026-12-$d',
    ],
    'protected_dates': ['2026-12-25'],
  };
}

void main() {
  setUpAll(
    () => installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    ),
  );
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    Widget app(Widget home) => RepaintBoundary(
      key: const ValueKey('capture'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: home,
      ),
    );

    testWidgets('streak screen $mode', (tester) async {
      tester.view.physicalSize = const Size(390, 1150);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = StreakController(
        repository: StreakRepository(api: _Fixture()),
        localMoods: () => [],
        moodChanges: const Stream.empty(),
        accountChanges: const Stream.empty(),
        syncResults: const Stream.empty(),
        tick: false,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(StreakDetailScreen(streak: 14, controller: controller)),
      );
      await tester.pumpAndSettle();
      await captureMoodReview(tester, 'st-screen-$mode');
    });

    testWidgets('ice breaking $mode', (tester) async {
      tester.view.physicalSize = const Size(390, 520);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showStreakSafe(
                  context,
                  date: '2026-12-25',
                  checkedToday: false,
                  onCheckIn: () {},
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      var elapsed = 0;
      for (final at in [250, 850, 1200, 1500, 2600]) {
        await tester.pump(Duration(milliseconds: at - elapsed));
        elapsed = at;
        // Capture this exact frame; the shared helper would let time run on.
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('capture')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/mood-selection-review/st-ice$at-$mode.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.pumpAndSettle();
    });

    for (final name in ['earned', 'trophy']) {
      testWidgets('$name pop-up $mode', (tester) async {
        tester.view.physicalSize = const Size(390, 520);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          app(
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => name == 'earned'
                      ? showRestDayEarned(context, onSeeStreak: () {})
                      : showNewTrophy(
                          context,
                          trophy: WellnessMilestone.catalog[3],
                          onSeeTrophies: () {},
                        ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await captureMoodReview(tester, 'st-$name-$mode');
      });
    }
  }
}

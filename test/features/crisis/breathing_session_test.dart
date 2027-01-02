import 'package:cozy_health/core/widgets/cozy_adaptive_layout.dart';
import 'package:cozy_health/features/crisis/presentation/screens/crisis_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('challenge requires two minutes of active breathing', (
    tester,
  ) async {
    var now = Duration.zero;
    await tester.pumpWidget(
      MaterialApp(
        home: BreathingExerciseScreen(
          elapsed: () => now,
          twoMinuteChallenge: true,
        ),
      ),
    );
    expect(find.text('2:00 remaining'), findsOneWidget);
    await tester.ensureVisible(find.text('Start'));
    await tester.tap(find.text('Start'));
    await tester.pump();
    now = const Duration(seconds: 119);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('0:01 remaining'), findsOneWidget);
    expect(find.text('Save progress'), findsNothing);
    now = const Duration(seconds: 120);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Save progress'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (width, expectedInset) in [(390.0, 24.0), (800.0, 124.0)]) {
    testWidgets('breathing has a visible start control at width $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const MaterialApp(home: BreathingExerciseScreen()),
      );
      expect(find.text('1:20 remaining'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('4 seconds'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      final primary = tester.getRect(
        find.byKey(const ValueKey('breathing-primary-control')),
      );
      expect(primary.left, expectedInset);
      expect(primary.right, width - expectedInset);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('cover display moves the single back action to the right', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(500, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const MaterialApp(
        home: CozyDuoWindow(
          previewFoldable: true,
          child: BreathingExerciseScreen(),
        ),
      ),
    );

    final back = find.byTooltip('Back');
    expect(back, findsOneWidget);
    expect(tester.getCenter(back).dx, greaterThan(440));
  });

  testWidgets(
    'timer preserves progress through pauses and backgrounding and completes once',
    (tester) async {
      var now = Duration.zero;
      await tester.pumpWidget(
        MaterialApp(home: BreathingExerciseScreen(elapsed: () => now)),
      );
      Future<void> tap(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pump();
      }

      await tap('Start');
      now = const Duration(seconds: 3);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('1:17 remaining'), findsOneWidget);
      expect(find.text('1 seconds'), findsOneWidget);
      await tap('Pause');
      now = const Duration(seconds: 33);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1:17 remaining'), findsOneWidget);
      await tap('Resume');
      now = const Duration(seconds: 34);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Hold'), findsOneWidget);
      expect(find.text('7 seconds'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      now = const Duration(seconds: 64);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('1:16 remaining'), findsOneWidget);
      await tap('Resume');
      now = const Duration(seconds: 140);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Breathing complete'), findsOneWidget);
      await tap('Breathe again');
      expect(find.text('1:20 remaining'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final answer in ['Better', 'Same']) {
    testWidgets('$answer ends the session without asking again', (
      tester,
    ) async {
      var now = Duration.zero;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => BreathingExerciseScreen(elapsed: () => now),
          ),
          GoRoute(path: '/home', builder: (_, __) => const Text('Home page')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.ensureVisible(find.text('Start'));
      await tester.tap(find.text('Start'));
      await tester.pump();
      now = const Duration(seconds: 80);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      expect(find.text('Home page'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}

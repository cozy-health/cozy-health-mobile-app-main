import 'package:cozy_health/features/home/presentation/widgets/quick_actions_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/local_fonts.dart';
import '../../support/surface_capture.dart';

void main() {
  setUpAll(installLocalTestFonts);
  tearDownAll(resetLocalTestFonts);

  Future<void> open(
    WidgetTester tester, {
    bool dark = false,
    bool narrow = false,
    bool includeSupport = false,
    ValueChanged<int>? onAction,
  }) async {
    tester.view.physicalSize = narrow
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          fontFamily: 'Outfit',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0460D8),
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(narrow ? 2 : 1)),
          child: RepaintBoundary(key: surfaceCaptureKey, child: child!),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showQuickActionsSheet(
                  context,
                  onMood: () => onAction?.call(0),
                  onJournal: () => onAction?.call(1),
                  onProvider: () => onAction?.call(2),
                  onBreathe: () => onAction?.call(3),
                  onGround: includeSupport ? () => onAction?.call(4) : null,
                  onContact: includeSupport ? () => onAction?.call(5) : null,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  for (final dark in [false, true]) {
    testWidgets('compact sheet renders all actions, dark=$dark', (
      tester,
    ) async {
      await open(tester, dark: dark);
      expect(find.text('What would you like to do?'), findsOneWidget);
      for (final title in [
        'Check in with your mood',
        'Open your journal',
        'Your provider',
        'Start breathing',
      ]) {
        expect(find.text(title).hitTestable(), findsOneWidget);
      }
      expect(find.text('Cancel').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await captureSurface(tester, 'quick-actions-${dark ? 'dark' : 'light'}');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickActionsSheet), findsNothing);
    });
  }

  testWidgets('expanded actions open the existing support destinations', (
    tester,
  ) async {
    int? selected;
    for (final (label, destination) in [
      ('Try grounding', 4),
      ('Contact next of kin', 5),
    ]) {
      await open(tester, includeSupport: true, onAction: (i) => selected = i);
      final action = find.text(label);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(selected, destination);
      expect(find.byType(QuickActionsSheet), findsNothing);
    }
  });

  testWidgets('large text on a narrow phone scrolls to the last action', (
    tester,
  ) async {
    int? selected;
    await open(tester, narrow: true, onAction: (value) => selected = value);
    expect(tester.takeException(), isNull);
    await captureSurface(tester, 'quick-actions-large-text');
    await tester.scrollUntilVisible(
      find.text('Start breathing'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Start breathing'));
    await tester.pumpAndSettle();
    expect(selected, 3);
    expect(find.byType(QuickActionsSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final entry in [
    'Check in with your mood',
    'Open your journal',
    'Your provider',
    'Start breathing',
  ].asMap().entries) {
    testWidgets('${entry.value} dismisses before invoking its destination', (
      tester,
    ) async {
      int? selected;
      await open(
        tester,
        onAction: (value) {
          expect(find.byType(QuickActionsSheet).hitTestable(), findsNothing);
          selected = value;
        },
      );
      await tester.tap(find.text(entry.value));
      await tester.pumpAndSettle();
      expect(selected, entry.key);
      expect(find.byType(QuickActionsSheet), findsNothing);
    });
  }

  for (final method in ['cancel', 'outside', 'back', 'swipe']) {
    testWidgets('$method dismisses without selecting an action', (
      tester,
    ) async {
      int? selected;
      await open(tester, onAction: (value) => selected = value);
      switch (method) {
        case 'cancel':
          await tester.tap(find.text('Cancel'));
        case 'outside':
          await tester.tapAt(const Offset(10, 40));
        case 'back':
          await tester.binding.handlePopRoute();
        case 'swipe':
          await tester.fling(
            find.text('What would you like to do?'),
            const Offset(0, 600),
            1600,
          );
      }
      await tester.pumpAndSettle();
      expect(find.byType(QuickActionsSheet), findsNothing);
      expect(selected, isNull);
    });
  }

  testWidgets('each action exposes one descriptive accessible button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      find.bySemanticsLabel(
        'Check in with your mood. Record how you feel right now',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Your provider. Messages and sharing'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}

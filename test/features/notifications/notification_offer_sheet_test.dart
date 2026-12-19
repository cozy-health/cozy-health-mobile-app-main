import 'package:cozy_health/core/services/push_notification_service.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/wellness_sheet.dart';
import 'package:cozy_health/features/notifications/presentation/widgets/notification_permission_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    RequestReminders request, {
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showWellnessSheet<bool>(
                context: context,
                builder: (_) =>
                    NotificationPermissionSheet(requestReminders: request),
              ),
              child: const Text('Reminders'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
  }

  final enable = find.byKey(const ValueKey('reminder-enable'));
  final decline = find.byKey(const ValueKey('reminder-decline'));

  testWidgets('permission denial remains actionable without a second sheet', (
    tester,
  ) async {
    var attempts = 0;
    await mount(tester, ({
      required journal,
      required streak,
      required affirmation,
    }) async {
      attempts++;
      expect(journal, isFalse);
      return ReminderPermissionResult.denied;
    });
    await tester.tap(enable);
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(
      find.text('Notifications are off. You can enable them in Settings.'),
      findsOneWidget,
    );
    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.byType(NotificationPermissionSheet), findsOneWidget);
    await tester.tap(decline);
    await tester.pumpAndSettle();
    expect(find.byType(NotificationPermissionSheet), findsNothing);
  });

  testWidgets(
    'retry preserves choices and closes only after permission succeeds',
    (tester) async {
      var calls = 0;
      await mount(tester, ({
        required journal,
        required streak,
        required affirmation,
      }) async {
        expect(journal, isTrue);
        return ++calls == 1
            ? ReminderPermissionResult.unavailable
            : ReminderPermissionResult.enabled;
      });
      final journal = find.byKey(const ValueKey('reminder-journal'));
      await tester.ensureVisible(journal);
      await tester.tap(journal);
      await tester.pumpAndSettle();
      await tester.tap(enable);
      await tester.pumpAndSettle();
      expect(
        find.text('Could not enable reminders. Please try again.'),
        findsOneWidget,
      );
      expect(tester.widget<WellnessSheetOption>(journal).selected, isTrue);
      await tester.tap(enable);
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.byType(NotificationPermissionSheet), findsNothing);
    },
  );

  testWidgets('large text keeps both permission actions reachable', (
    tester,
  ) async {
    await mount(
      tester,
      ({required journal, required streak, required affirmation}) async =>
          ReminderPermissionResult.enabled,
      scale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(enable.hitTestable(), findsNothing);
    await tester.ensureVisible(enable);
    await tester.pumpAndSettle();
    expect(enable.hitTestable(), findsOneWidget);
    await tester.ensureVisible(decline);
    await tester.pumpAndSettle();
    expect(decline.hitTestable(), findsOneWidget);
    expect(tester.getSize(enable).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(decline).height, greaterThanOrEqualTo(48));
    await tester.tap(decline);
    await tester.pumpAndSettle();
  });
}

import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/core/widgets/safety_help_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  for (final providerNote in [false, true]) {
    testWidgets('Safety entry opens the crisis hub, note=$providerNote', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                Scaffold(body: SafetyHelpAction(providerNote: providerNote)),
          ),
          GoRoute(
            path: AppRouter.crisisHub,
            builder: (_, _) => const Scaffold(body: Text('Safety destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      final action = find.byType(SafetyHelpAction);
      expect(tester.getSize(action).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Safety destination'), findsOneWidget);
    });
  }
}

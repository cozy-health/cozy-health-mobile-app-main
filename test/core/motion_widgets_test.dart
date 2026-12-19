import 'package:cozy_health/core/widgets/motion_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  double opacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(TextField),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  Widget app({required bool loading, bool reduce = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Scaffold(
        body: FadeIn(loading: loading, child: const TextField()),
      ),
    ),
  );

  testWidgets('fades when loading ends and keeps typed text', (tester) async {
    await tester.pumpWidget(app(loading: true));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kept');
    await tester.pumpWidget(app(loading: false));
    expect(opacity(tester), lessThan(1));
    await tester.pumpAndSettle();
    expect(opacity(tester), 1);
    expect(find.text('kept'), findsOneWidget);
  });

  testWidgets('does not move for people who ask for less motion', (
    tester,
  ) async {
    await tester.pumpWidget(app(loading: false, reduce: true));
    expect(opacity(tester), 1);
  });
}

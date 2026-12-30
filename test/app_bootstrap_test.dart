import 'dart:async';

import 'package:cozy_health/main.dart' show bootstrapForTesting;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ready = SizedBox(key: ValueKey('ready'));
  final recovery = find.textContaining(
    'We couldn’t open your saved information',
  );
  final retry = find.text('Try again');
  final slow = find.text('Still opening…');

  testWidgets('slow preparation stays pending and can still finish', (
    tester,
  ) async {
    final preparation = Completer<void>();
    await tester.pumpWidget(
      bootstrapForTesting(() => preparation.future, ready),
    );
    await tester.pump(const Duration(milliseconds: 7999));
    expect(slow, findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(slow, findsOneWidget);
    expect(recovery, findsNothing);
    expect(retry, findsNothing);
    preparation.complete();
    await tester.pumpAndSettle();
    expect(slow, findsNothing);
    expect(find.byKey(ready.key!), findsOneWidget);
  });

  testWidgets('only a thrown failure offers a retry, even after a delay', (
    tester,
  ) async {
    final preparation = Completer<void>();
    var attempts = 0;
    await tester.pumpWidget(
      bootstrapForTesting(
        () => ++attempts == 1 ? preparation.future : Future<void>.value(),
        ready,
      ),
    );
    await tester.pump(const Duration(seconds: 9));
    expect(slow, findsOneWidget);
    preparation.completeError(StateError('startup failed'));
    await tester.pumpAndSettle();
    expect(slow, findsNothing);
    expect(recovery, findsOneWidget);
    expect(retry, findsOneWidget);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byKey(ready.key!), findsOneWidget);
  });

  testWidgets('successful preparation cancels the slow notice', (tester) async {
    await tester.pumpWidget(bootstrapForTesting(() async {}, ready));
    await tester.pumpAndSettle();
    expect(find.byKey(ready.key!), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(slow, findsNothing);
    expect(recovery, findsNothing);
    expect(retry, findsNothing);
    expect(find.byKey(ready.key!), findsOneWidget);
  });
}

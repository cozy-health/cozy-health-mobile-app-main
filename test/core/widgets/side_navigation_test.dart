import 'package:cozy_health/core/widgets/cozy_adaptive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<bool> side(
    WidgetTester tester,
    Size size, {
    TargetPlatform platform = TargetPlatform.iOS,
    bool foldable = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    late bool result;
    await tester.pumpWidget(
      CozyDuoWindow(
        previewFoldable: foldable,
        child: MaterialApp(
          theme: ThemeData(platform: platform),
          home: Builder(
            builder: (context) {
              result = CozyDuoLayout.sideNavigation(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('the iPhone Duo puts its tabs on the side', (tester) async {
    expect(await side(tester, const Size(466, 678)), isTrue);
    expect(await side(tester, const Size(951, 669)), isTrue);
    expect(await side(tester, const Size(669, 951)), isFalse);
  });

  testWidgets('phones and iPads keep the bottom bar', (tester) async {
    for (final size in const [
      Size(390, 844),
      Size(440, 956),
      Size(580, 780),
      Size(1133, 744),
      Size(1194, 834),
      Size(834, 1194),
    ]) {
      expect(await side(tester, size), isFalse, reason: '$size');
    }
  });

  testWidgets('Android moves them only on a foldable', (tester) async {
    const sideways = Size(884, 700);
    const android = TargetPlatform.android;
    expect(await side(tester, sideways, platform: android), isFalse);
    expect(
      await side(tester, sideways, platform: android, foldable: true),
      isTrue,
    );
  });
}

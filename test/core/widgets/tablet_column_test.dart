import 'dart:ui';

import 'package:cozy_health/core/widgets/tablet_column.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<double> pageWidth(
    WidgetTester tester,
    Size size, [
    DisplayFeatureType? feature,
  ]) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    const page = Key('page');
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            displayFeatures: [
              if (feature != null)
                DisplayFeature(
                  bounds: feature == DisplayFeatureType.cutout
                      ? Rect.fromLTWH(size.width / 2 - 20, 0, 40, 30)
                      : Rect.fromLTWH(size.width / 2 - 8, 0, 16, size.height),
                  type: feature,
                  state: DisplayFeatureState.unknown,
                ),
            ],
          ),
          child: child!,
        ),
        home: Builder(
          builder: (context) => tabletColumn(
            ModalRoute.of(context)! as PageRoute<dynamic>,
            context,
            const SizedBox.expand(key: page),
          ),
        ),
      ),
    );
    return tester.getSize(find.byKey(page)).width;
  }

  testWidgets('a tablet page is a centred column, even with a cutout', (
    tester,
  ) async {
    const tablet = Size(834, 1194);
    expect(await pageWidth(tester, tablet), 600);
    expect(await pageWidth(tester, tablet, DisplayFeatureType.cutout), 600);
  });

  testWidgets('a page that only fills its parent keeps its height', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(834, 1194);
    addTearDown(tester.view.reset);
    const cover = Key('cover');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => tabletColumn(
            ModalRoute.of(context)! as PageRoute<dynamic>,
            context,
            // The shape of a locked journal: a hidden page under a cover.
            const Stack(
              children: [
                Offstage(child: SizedBox.expand()),
                Positioned.fill(child: SizedBox(key: cover)),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(cover)), const Size(600, 1194));
  });

  testWidgets('phones and split hinges keep the full width', (tester) async {
    expect(await pageWidth(tester, const Size(390, 844)), 390);
    expect(
      await pageWidth(tester, const Size(884, 841), DisplayFeatureType.hinge),
      884,
    );
  });
}

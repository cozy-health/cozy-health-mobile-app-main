import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/bottom_navigation_bar.dart';
import 'package:cozy_health/core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/app_button.dart';
import 'package:cozy_health/core/widgets/wellness_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/local_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(
    () => installLocalTestFonts(
      useRealFonts: true,
      visualFontPath: 'test/golden_assets/Outfit.ttf',
    ),
  );
  tearDownAll(resetLocalTestFonts);

  testWidgets('iOS sheet uses the popup route and returns the selected value', (
    tester,
  ) async {
    String? value;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              text: 'Choose',
              onPressed: () async {
                value = await showWellnessSheet<String>(
                  context: context,
                  builder: (context) => WellnessSheet(
                    title: 'New entry',
                    children: [
                      WellnessSheetOption(
                        label: 'Free',
                        onPressed: () => Navigator.pop(context, 'free'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    final down = await tester.startGesture(
      tester.getCenter(find.text('Choose')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, .97);
    expect(scale.duration, const Duration(milliseconds: 100));
    await down.up();
    await tester.pumpAndSettle();
    expect(
      ModalRoute.of(tester.element(find.text('Free'))),
      isA<CupertinoModalPopupRoute<String>>(),
    );
    await tester.tap(find.text('Free'));
    await tester.pumpAndSettle();
    expect(value, 'free');
    expect(find.text('New entry'), findsNothing);
  });

  testWidgets(
    'all five tabs use a single movable selection and stay reachable at 200%',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      var current = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: StatefulBuilder(
              builder: (context, update) => Scaffold(
                bottomNavigationBar: CustomBottomNavigationBar(
                  floating: true,
                  currentIndex: current,
                  onTap: (i) => update(() => current = i),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Activity',
        'Provider',
        'Community',
        'Journal',
        'Home',
      ]) {
        final text = find.text(label);
        await tester.ensureVisible(text);
        await tester.pumpAndSettle();
        await tester.tap(text);
        await tester.pumpAndSettle();
        final lens = find.byKey(const ValueKey('tab-highlight'));
        expect(lens, findsOneWidget);
        expect(
          tester.getCenter(lens).dx,
          closeTo(tester.getCenter(text).dx, 1),
        );
        expect(text.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final dark in [false, true]) {
    testWidgets('floating selection, scaling and keyboard in dark=$dark', (
      tester,
    ) async {
      addTearDown(() => tester.view.reset());
      tester.view.devicePixelRatio = 1;
      var selected = 0;
      for (final size in [
        const Size(390, 844),
        const Size(360, 640),
        const Size(430, 932),
        const Size(768, 1024),
        const Size(1024, 768),
      ]) {
        tester.view.physicalSize = size;
        for (final scale in [1.0, 2.0]) {
          selected = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: scale == 2,
                ),
                child: child!,
              ),
              home: StatefulBuilder(
                builder: (context, rebuild) => Scaffold(
                  appBar: AppBar(title: const Text('History')),
                  body: Center(
                    child: AppButton(
                      text: 'Open',
                      onPressed: () => showWellnessSheet<void>(
                        context: context,
                        builder: (context) => const WellnessSheet(
                          title: 'New entry',
                          children: [TextField()],
                        ),
                      ),
                    ),
                  ),
                  bottomNavigationBar: CustomBottomNavigationBar(
                    floating: true,
                    currentIndex: selected,
                    onTap: (i) => rebuild(() => selected = i),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final lens = find.byKey(const ValueKey('tab-highlight'));
          final original = tester.getCenter(lens);
          expect(tester.getSize(lens).height, greaterThanOrEqualTo(64));
          await tester.tap(find.text('Activity'));
          await tester.pump();
          final animation = tester.widget<AnimatedPositionedDirectional>(lens);
          expect(
            animation.duration,
            scale == 2 ? Duration.zero : const Duration(milliseconds: 220),
          );
          expect(animation.curve, Curves.easeOutCubic);
          if (scale == 1) {
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.getCenter(lens).dx, greaterThan(original.dx));
          }
          await tester.pumpAndSettle();
          expect(
            tester.getCenter(lens).dx,
            closeTo(tester.getCenter(find.text('Activity')).dx, 1),
          );
          expect(
            tester.getSize(find.byType(AppButton)).height,
            greaterThanOrEqualTo(60),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          tester.view.viewInsets = const FakeViewPadding(bottom: 240);
          await tester.pumpAndSettle();
          expect(
            tester.getBottomLeft(find.byType(TextField)).dy,
            lessThanOrEqualTo(size.height - 240),
          );
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('wellness-sheet-close')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  }
  testWidgets(
    'stagger caps at six and reduce motion shows content immediately',
    (tester) async {
      Widget frame(bool reduced) => MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Column(
            children: [
              for (var i = 0; i < 7; i++)
                ArriveIn(index: i, animate: true, child: Text('row $i')),
            ],
          ),
        ),
      );
      await tester.pumpWidget(frame(false));
      await tester.pump(const Duration(milliseconds: 80));
      double opacity(int i) => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('row $i'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(opacity(0), greaterThan(0));
      expect(opacity(5), 0);
      expect(opacity(6), 1);
      await tester.pumpWidget(frame(true));
      expect(opacity(5), 1);
      await tester.pumpAndSettle();
    },
  );
}

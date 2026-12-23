import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/theme/glass_tokens.dart';
import 'package:cozy_health/core/widgets/app_pressable.dart';
import 'package:cozy_health/core/widgets/bottom_navigation_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/local_fonts.dart';
import '../../support/surface_capture.dart';

void main() {
  const labels = ['Home', 'Activity', 'Provider', 'Community', 'Journal'];
  const glass = GlassTokens();
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  bool getExpectedGlass() => const bool.hasEnvironment('FLUTTER_GLASS_NAV')
      ? const bool.fromEnvironment('FLUTTER_GLASS_NAV')
      : defaultTargetPlatform == TargetPlatform.iOS;

  setUpAll(
    () => installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    ),
  );
  tearDownAll(resetLocalTestFonts);

  test('Glass label contrast clears both backdrop extremes', () {
    double ratio(Color first, Color second) {
      final a = first.computeLuminance();
      final b = second.computeLuminance();
      return a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
    }

    expect(glass.lensWidth, lessThanOrEqualTo(glass.minimumTabWidth));
    expect(glass.radius, glass.height / 2);
    expect(glass.lensHeight, lessThan(glass.height));
    for (final brightness in Brightness.values) {
      for (final backdrop in [Colors.black, Colors.white]) {
        for (final selected in [false, true]) {
          final ink = glass.labelInk(brightness, selected: selected);
          final ratios = [glass.tintTop(brightness), glass.tint(brightness)]
              .map((tint) {
                final surface = Color.alphaBlend(tint, backdrop);
                return ratio(
                  ink,
                  selected
                      ? Color.alphaBlend(glass.lens(ink), surface)
                      : surface,
                );
              });
          final minimum = ratios.reduce((a, b) => a < b ? a : b);
          debugPrint(
            '$brightness backdrop ${backdrop.toARGB32()} selected=$selected: ${minimum.toStringAsFixed(2)}',
          );
          expect(minimum, greaterThanOrEqualTo(4.5));
        }
      }
    }
  });

  for (final dark in [false, true]) {
    for (final width in [360.0, 390.0, 430.0]) {
      testWidgets(
        'Glass silhouette ${width.toInt()} dark=$dark',
        (tester) async {
          final theme = (dark ? AppTheme.dark : AppTheme.light);
          final fontTheme = theme.copyWith(
            textTheme: theme.textTheme.copyWith(
              bodyMedium: theme.textTheme.bodyMedium!.copyWith(
                fontFamily: 'Outfit',
              ),
            ),
          );
          final current = ValueNotifier(0);
          addTearDown(current.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: fontTheme,
              home: Center(
                child: RepaintBoundary(
                  key: surfaceCaptureKey,
                  child: SizedBox(
                    width: width,
                    height: 184,
                    child: Scaffold(
                      extendBody: true,
                      body: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 58),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Your check-in rhythm',
                                    style: fontTheme.textTheme.bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Small steps. Your pace.',
                                    style: fontTheme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      bottomNavigationBar: ValueListenableBuilder<int>(
                        valueListenable: current,
                        builder: (context, selected, _) =>
                            CustomBottomNavigationBar(
                              currentIndex: selected,
                              onTap: (index) => current.value = index,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final bar = find.byKey(const ValueKey('cozy-glass-navigation'));
          final lens = find.byKey(const ValueKey('cozy-glass-selection-lens'));
          if (!getExpectedGlass()) {
            expect(bar, findsNothing);
            return;
          }
          void checkLens() {
            final outer = tester.getRect(bar);
            final inner = tester.getRect(lens);
            final path = const StadiumBorder().getOuterPath(outer.deflate(2));
            final lensPath = const StadiumBorder().getOuterPath(inner);
            for (final metric in lensPath.computeMetrics()) {
              for (var i = 0; i < 64; i++) {
                expect(
                  path.contains(
                    metric
                        .getTangentForOffset(metric.length * i / 64)!
                        .position,
                  ),
                  isTrue,
                );
              }
            }
            expect(inner.width, closeTo(glass.lensWidth, .001));
            expect(inner.height, closeTo(glass.lensHeight, .001));
            expect(inner.center.dy, lessThan(outer.center.dy));
          }

          for (final index in [0, 2, 4]) {
            final tab = find.text(labels[index]);
            final target = find.ancestor(
              of: tab,
              matching: find.byType(AppPressable),
            );
            expect(
              tester.getSize(target).shortestSide,
              greaterThanOrEqualTo(48),
            );
            await tester.tap(tab);
            await tester.pump();
            await tester.pump(glass.lensDuration * .5);
            checkLens();
            await tester.pumpAndSettle();
            checkLens();
            await captureSurface(
              tester,
              'glass-${dark ? 'dark' : 'light'}-${width.toInt()}-${labels[index]}',
            );
          }
          expect(tester.takeException(), isNull);
        },
        variant: const TargetPlatformVariant({TargetPlatform.iOS}),
      );
    }
  }

  ThemeData withLabelFont(String family) {
    final theme = AppTheme.light;
    return theme.copyWith(
      textTheme: theme.textTheme.copyWith(
        bodyMedium: theme.textTheme.bodyMedium!.copyWith(fontFamily: family),
      ),
    );
  }

  Map<String, double> measure(
    ThemeData theme, {
    double maxWidth = double.infinity,
  }) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    );
    final style = theme.textTheme.bodyMedium!.copyWith(
      fontSize: glass.labelSize,
      fontWeight: FontWeight.w600,
    );
    final widths = <String, double>{};
    for (final label in labels) {
      painter.text = TextSpan(text: label, style: style);
      painter.layout(maxWidth: maxWidth);
      widths[label] = painter.didExceedMaxLines
          ? double.infinity
          : painter.width;
    }
    painter.dispose();
    return widths;
  }

  double labelBudget(double width) =>
      (width - glass.margins.horizontal) / labels.length - 2 * glass.labelInset;

  Future<void> mount(
    WidgetTester tester,
    ThemeData theme,
    double width, {
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: width,
              child: CustomBottomNavigationBar(currentIndex: 0, onTap: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in [360.0, 390.0, 412.0, 430.0]) {
    testWidgets(
      'Outfit renders the expected bar at ${width.toInt()} logical pixels',
      (tester) async {
        final theme = withLabelFont('Outfit');
        await mount(tester, theme, width);
        expect(
          find.byType(BackdropFilter),
          getExpectedGlass() ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
      variant: platforms,
    );
  }

  testWidgets('Outfit at 360 and 1.3x text uses the opaque bar', (
    tester,
  ) async {
    await mount(tester, withLabelFont('Outfit'), 360, textScale: 1.3);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Home').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: platforms);

  testWidgets('Outfit fit boundary and 430-pixel Ahem comparison', (
    tester,
  ) async {
    final outfit = withLabelFont('Outfit');
    final ahem = withLabelFont('Ahem');
    final stock = AppTheme.light;
    final nav = find.byType(CustomBottomNavigationBar);
    await mount(tester, ahem, 430);
    final ahemWidths = measure(Theme.of(tester.element(nav)));
    expect(find.byType(BackdropFilter), findsNothing);
    await mount(tester, stock, 430);
    final stockWidths = measure(Theme.of(tester.element(nav)));
    expect(
      find.byType(BackdropFilter),
      getExpectedGlass() ? findsOneWidget : findsNothing,
    );

    await mount(tester, outfit, 430);
    final context = tester.element(nav);
    final mountedOutfit = Theme.of(context);
    debugPrint('Unconstrained Outfit widths: ${measure(mountedOutfit)}');
    debugPrint(
      'Outfit at 360 (Infinity means line overflow): '
      '${measure(mountedOutfit, maxWidth: labelBudget(360))}',
    );
    debugPrint(
      '430 label budget: ${labelBudget(430)}; Ahem: $ahemWidths; stock test theme: $stockWidths',
    );
    expect(ahemWidths['Community'], greaterThan(labelBudget(430)));
    for (final label in labels) {
      expect(
        stockWidths[label],
        closeTo(measure(mountedOutfit)[label]!, .01),
        reason: 'The app theme already uses Outfit for $label.',
      );
    }

    if (getExpectedGlass()) {
      bool fits(double width) =>
          CustomBottomNavigationBar.canUseGlass(context, width);
      var low = 330.0;
      var high = 360.0;
      expect(fits(low), isFalse);
      expect(fits(high), isTrue);
      while (high - low > .00001) {
        final midpoint = (low + high) / 2;
        if (fits(midpoint)) {
          high = midpoint;
        } else {
          low = midpoint;
        }
      }
      debugPrint(
        'Outfit constrained threshold: ($low, $high]; label budget ${labelBudget(high)}',
      );
      expect(labelBudget(360) - labelBudget(high), greaterThanOrEqualTo(2));
      await mount(tester, outfit, high.ceilToDouble() - 1);
      expect(find.byType(BackdropFilter), findsNothing);
      await mount(tester, outfit, high.ceilToDouble());
      expect(find.byType(BackdropFilter), findsOneWidget);
    }
  }, variant: platforms);
}

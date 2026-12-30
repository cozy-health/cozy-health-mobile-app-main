import 'package:cozy_health/core/widgets/mood_artwork.dart';
import 'package:cozy_health/features/mood_check_in/presentation/screens/mood_intensity_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

bool containsValue(SemanticsNode node, String value) {
  if (node.value == value) return true;
  var found = false;
  node.visitChildren((child) {
    found = containsValue(child, value) || found;
    return true;
  });
  return found;
}

void main() {
  for (final reducedMotion in [false, true]) {
    testWidgets(
      'intensity feedback and semantics, reduced motion $reducedMotion',
      (tester) async {
        var value = 3;
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reducedMotion),
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, update) => MoodIntensityControl(
                    value: value,
                    feeling: 'Resentful',
                    mood: 'angry',
                    onChanged: (next) => update(() => value = next),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Moderate'), findsOneWidget);
        expect(find.text('3 out of 5'), findsOneWidget);
        final preview = find.byKey(const ValueKey('intensity-mood-scale'));
        final initialScale = tester.widget<AnimatedScale>(preview).scale;
        expect(
          tester.widget<MoodArtwork>(find.byType(MoodArtwork)).mood,
          'angry',
        );
        final originalAsset =
            (tester.widget<Image>(find.byType(Image)).image as AssetImage)
                .assetName;
        expect(originalAsset, MoodArtwork.assetFor('angry'));
        const labels = ['Slight', 'Mild', 'Moderate', 'Strong', 'Very strong'];
        for (var level = 1; level <= 5; level++) {
          tester.widget<Slider>(find.byType(Slider)).onChanged!(
            level.toDouble(),
          );
          await tester.pumpAndSettle();
          expect(value, level);
          expect(
            find.text('$level out of 5'),
            findsOneWidget,
          );
          expect(
            containsValue(
              tester.getSemantics(find.bySemanticsLabel('Resentful intensity')),
              '${labels[level - 1]}, $level out of 5',
            ),
            isTrue,
          );
        }
        final last = tester.widget<AnimatedScale>(preview);
        expect(last.scale, greaterThan(initialScale));
        expect(
          (tester.widget<Image>(find.byType(Image)).image as AssetImage)
              .assetName,
          originalAsset,
        );
        expect(last.duration, Duration(milliseconds: reducedMotion ? 0 : 200));

        // Exercise the actual tap gesture, rather than only the callback.
        final rect = tester.getRect(find.byType(Slider));
        await tester.tapAt(Offset(rect.left + 25, rect.center.dy));
        await tester.pumpAndSettle();
        expect(value, 1);
        semantics.dispose();
      },
    );
  }
}

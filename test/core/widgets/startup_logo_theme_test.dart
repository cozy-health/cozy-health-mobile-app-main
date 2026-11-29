import 'dart:ui' as ui;
import '../../support/local_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/startup_cover.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(installLocalTestFonts);
  tearDown(resetLocalTestFonts);
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('startup logo corners retain the ${brightness.name} surface', (
      tester,
    ) async {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;
      const key = ValueKey('logo-theme-capture');
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: ColoredBox(
                  color: theme.colorScheme.surface,
                  child: const StartupIcon(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      final image = await tester.runAsync(
        () => boundary.toImage(pixelRatio: 1),
      );
      final bytes = await tester.runAsync(
        () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
      );
      final color = theme.colorScheme.surface;
      for (final point in [
        const Offset(1, 1),
        Offset(image!.width - 2, image.height - 2),
      ]) {
        final offset = (point.dy.toInt() * image.width + point.dx.toInt()) * 4;
        expect(bytes!.getUint8(offset), (color.r * 255).round());
        expect(bytes.getUint8(offset + 1), (color.g * 255).round());
        expect(bytes.getUint8(offset + 2), (color.b * 255).round());
      }
      image.dispose();
    });
  }
}

import 'package:flutter/material.dart';

/// Scoped Home and Feeling design values; does not recolour other app surfaces.
@immutable
class WellnessTokens {
  const WellnessTokens();
  double get page => 20;
  double get headerSize => 26;
  double get buttonHeight => 60;
  static const actionRadius = 18.0;
  double get buttonRadius => actionRadius;
  double get sheetHeading => 20;
  double get sheetLabel => 15;
  double get tabBottom => 10;
  double get tabInset => 7;
  double get sheetRadius => 28;
  double get sheetRowGap => 10;
  double get sheetCaption => 13;
  double get confirmationWidth => 310;
  Color get actionBlue => const Color(0xFF005FD6);
  Duration get tabDuration => const Duration(milliseconds: 220);
  Duration get stagger => const Duration(milliseconds: 40);
  int get staggerLimit => 6;
  double get tabRadius => 30;
  double get highlightRadius => 23;
  double get tabHeight => 64;
  double get highlightWidth => 76;
  double get tabLabel => 12;
  double get barMaxWidth => 560;
  Color tabInk(bool dark) => dark ? const Color(0xFF8AB8FF) : actionBlue;
  Color tabMuted(bool dark) => Color(dark ? 0xFFA8A8A8 : 0xFF6B6B6B);
  Color tabFill(bool dark) => Color(dark ? 0xFF1B2F52 : 0xFFE5F0FF);
  Color tabBorder(bool dark) => Color(dark ? 0xFF333333 : 0xFFE6E4DE);
  Color tabShadow(bool dark) => Color(dark ? 0x73000000 : 0x14000000);
  double get onboardingArtworkHeight => 208;
  double get onboardingContentWidth => 460;
  double get onboardingCompactHeight => 720;
  double get preferenceIcon => 20;
  double get gap => 16;
  double get small => 8;
  double get tight => 4;
  double get contentGap => 12;
  double get sectionSpacing => 20;
  double get section => 24;
  double get radius => 24;
  double get tileRadius => 16;
  double get heading => 28;
  double get label => 14;
  double get streakIcon => 40;
  double get face => 48;
  double get compactFace => 40;
  double get tileHeight => 96;
  double get compactTileHeight => 76;
  double get touch => 48;
  double get actionIcon => 24;
  double get floatingSize => 56;
  double get floatingGap => 16;
  double get floatingInset => 16;
  double get floatingClearance =>
      floatingInset + floatingSize * 2 + floatingGap + small;
  double get breakpoint => 280;
  // Original article lettering/clock hands require a light illustration plate.
  // Artwork colours stay unchanged across user themes.
  Color get artworkSurface => Colors.white;

  /// Dims a whole white-backed picture in dark mode so it does not glare.
  ColorFilter artworkDim(Brightness brightness) => ColorFilter.mode(
    brightness == Brightness.dark ? const Color(0xFFCFCFCF) : Colors.white,
    BlendMode.modulate,
  );
  Duration get transition => const Duration(milliseconds: 180);
  // Long enough for the logo pieces and the name to arrive.
  Duration get launchMinimum => const Duration(milliseconds: 1400);
  Duration get launchExit => const Duration(milliseconds: 280);
  Duration get launchTimeout => const Duration(seconds: 8);
  double get launchIcon => 96;
  double get launchEndScale => .92;
  Curve get exitCurve => Curves.easeOutCubic;
  Color canvas(Brightness brightness, bool contrast) => contrast
      ? brightness == Brightness.dark
            ? Colors.black
            : Colors.white
      : brightness == Brightness.dark
      ? const Color(0xFF0C0E0E)
      : const Color(0xFFF9F8F3);

  /// Shared check-in/reset fill derives from the live user accent.
  Color accentPanel(ColorScheme scheme) => Color.alphaBlend(
    scheme.primary.withValues(
      alpha: scheme.brightness == Brightness.dark ? .20 : .12,
    ),
    scheme.surface,
  );
  Color reminder(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFF302810)
      : const Color(0xFFFFF3CE);
}

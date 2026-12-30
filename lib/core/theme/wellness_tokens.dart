import 'package:flutter/material.dart';

/// Scoped Home and Feeling design values; does not recolour other app surfaces.
@immutable
class WellnessTokens {
  const WellnessTokens();
  double get page => 20;
  double get introInset => 24;
  double introArt(bool dark) => dark ? 270 : 340;
  double welcomeArt(bool dark) => dark ? 262 : 370;
  Color fieldEdge(bool dark) => Color(dark ? 0xFF5A5A5A : 0xFFB9B8B1);
  Color formWarning(bool dark) => Color(dark ? 0xFF3A1512 : 0xFFFDF3F1);
  Color warningEdge(bool dark) => Color(dark ? 0xFF6B2A25 : 0xFFE4B9B3);
  Color warningInk(bool dark) => Color(dark ? 0xFFF2A19B : 0xFFB3261E);
  Color reminderInk(String time, bool dark) => switch (time) {
    'morning' => Color(dark ? 0xFFFF9F45 : 0xFFE8710A),
    'afternoon' => Color(dark ? 0xFFFFC940 : 0xFFE09600),
    _ => Color(dark ? 0xFFA5A0FF : 0xFF4F46C8),
  };
  TextStyle entryBody(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!.copyWith(
        fontSize: tabBody,
        height: 1.4,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        letterSpacing: 0,
      );
  double get introSegment => 78;
  double get introGap => 6;
  double get tourWidth => 342;
  double get tourInset => 24;
  Color tourShade(bool dark) => Color(dark ? 0xBF000000 : 0xB80A101E);
  TextStyle entryHeading(BuildContext context) =>
      Theme.of(context).textTheme.headlineMedium!.copyWith(
        fontSize: headerSize,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: primaryText(context),
      );
  Color primaryText(BuildContext context) {
    final theme = Theme.of(context);
    return MediaQuery.highContrastOf(context)
        ? theme.colorScheme.onSurface
        : tabText(theme.brightness == Brightness.dark);
  }

  double get sectionTitle => 18;
  double get tabBody => 15;
  double get dayWidth => 42;
  double get dayHeight => 58;
  double get dayFace => 32;
  double get streakTitle => 20;
  double get illustrationSize => 80;
  double get featureImage => 68;
  double get articleImage => 44;
  Color tabText(bool dark) => Color(dark ? 0xFFF2F2EE : 0xFF333333);
  Color warmPlate(bool dark) => Color(dark ? 0xFF3A2317 : 0xFFFDEDE4);
  Color dayColor(String? mood, bool dark) => switch (mood) {
    'happy' => Color(dark ? 0xFF1C2C4C : 0xFFE3ECFD),
    'good' => Color(dark ? 0xFF3B3012 : 0xFFFFF0C4),
    'sad' => Color(dark ? 0xFF11363B : 0xFFD9F3F3),
    'spectacular' => Color(dark ? 0xFF402030 : 0xFFFCE1EA),
    'angry' => warmPlate(dark),
    'upset' => Color(dark ? 0xFF25234C : 0xFFE7E4FF),
    _ => Color(dark ? 0xFF232525 : 0xFFF2F1EC),
  };
  TextStyle sectionStyle(BuildContext context) => TextStyle(
    color: primaryText(context),
    fontSize: sectionTitle,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );
  TextStyle get bodyStyle =>
      TextStyle(fontSize: tabBody, fontWeight: FontWeight.w400, height: 1.4);
  TextStyle get subtitleStyle =>
      TextStyle(fontSize: label, fontWeight: FontWeight.w400, height: 1.4);
  double get tabTitle => 26;
  double get tabCaption => 13;
  double get chipRadius => 14;
  double get messageRadius => 22;
  double get greetingSize => 22;
  static const savedSurface = Color(0xFF2B2B2B);
  static const savedTick = Color(0xFF7ED99A);
  static const pendingTick = Color(0xFFFFD666);
  double get profileSize => 52;
  double get providerSize => 60;
  double get moodRadius => 20;
  Color get providerGradientEnd => const Color(0xFF9CC4F5);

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
  double get floatingSize => 48;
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

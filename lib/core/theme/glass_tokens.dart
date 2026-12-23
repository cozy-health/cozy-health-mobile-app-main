import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';

@immutable
class GlassTokens {
  const GlassTokens();

  static const _hasOverride = bool.hasEnvironment('FLUTTER_GLASS_NAV');
  static const _override = bool.fromEnvironment('FLUTTER_GLASS_NAV');
  static const _androidDefault = false;

  static bool get enabled {
    if (_hasOverride) return _override;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => true,
      TargetPlatform.android => _androidDefault,
      _ => false,
    };
  }

  double get blurSigma => 18;
  double get height => 72;
  double get radius => height / 2;
  EdgeInsets get margins => const EdgeInsets.fromLTRB(12, 6, 12, 8);
  // The selected mark: a small pill behind the icon.
  double get lensWidth => 46;
  double get lensHeight => 30;
  double get rimWidth => 1;
  double get bottomFadeStartAlpha => .88;
  double get labelInset => 2;
  double get minimumTabWidth => 48;
  double get labelSize => 11;
  double get maximumScaledLabelSize => 13.2;
  Duration get lensDuration => const Duration(milliseconds: 200);

  Color tint(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFF080909).withValues(alpha: .86)
      : AppColors.navBarLight.withValues(alpha: .80);

  Color tintTop(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFF111313).withValues(alpha: .86)
      : const Color(0xFFFFFDF8).withValues(alpha: .82);

  Color unselectedInk(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFE1E3E3)
      : const Color(0xFF515151);

  Color labelInk(Brightness brightness, {required bool selected}) => !selected
      ? unselectedInk(brightness)
      : brightness == Brightness.dark
      ? const Color(0xFF9CC2FF)
      : const Color(0xFF00479E);

  Color highlight(Brightness brightness) => AppColors.white.withValues(
    alpha: brightness == Brightness.dark ? .38 : .80,
  );

  Color rim(Brightness brightness) => brightness == Brightness.dark
      ? AppColors.white.withValues(alpha: .26)
      : AppColors.black.withValues(alpha: .16);

  Color lens(Color ink) => ink.withValues(alpha: .12);

  BoxShadow shadow(Brightness brightness) => BoxShadow(
    color: AppColors.black.withValues(
      alpha: brightness == Brightness.dark ? .28 : .12,
    ),
    blurRadius: 18,
    offset: const Offset(0, 4),
  );
}

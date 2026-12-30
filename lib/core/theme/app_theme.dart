import 'package:flutter/cupertino.dart';
import '../widgets/tablet_column.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';
import 'cozy_colors.dart';
import 'wellness_tokens.dart';

/// The one corner shape for buttons; matches AppButton and WellnessAction.
const buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(WellnessTokens.actionRadius)),
);

Widget _backIcon(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: colors.surface,
      shape: BoxShape.circle,
      border: Border.all(color: colors.outlineVariant),
    ),
    child: Icon(Icons.arrow_back, size: 20, color: colors.onSurface),
  );
}

/// One back arrow on every platform. Constant, so rebuilding the theme does
/// not count as a change and start a theme animation.
const _backArrow = ActionIconThemeData(backButtonIconBuilder: _backIcon);

class AppTheme {
  static const PageTransitionsTheme _nativePageTransitions =
      PageTransitionsTheme(
        builders: {
          TargetPlatform.android: TabletColumnTransitions(
            PredictiveBackPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: TabletColumnTransitions(
            CupertinoPageTransitionsBuilder(),
          ),
          TargetPlatform.macOS: TabletColumnTransitions(
            CupertinoPageTransitionsBuilder(),
          ),
        },
      );

  /// Apply the persisted accent before deriving high-contrast themes.
  static ThemeData withAccent(ThemeData theme, Color accent) {
    final onAccent = accent.computeLuminance() > .179
        ? Colors.black
        : Colors.white;
    // Deep accents are hard to read as text on the dark background.
    final linkInk =
        theme.brightness == Brightness.dark && accent.computeLuminance() < .25
        ? Color.lerp(accent, Colors.white, .42)!
        : accent;
    return theme.copyWith(
      primaryColor: accent,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: theme.brightness,
        primaryColor: accent,
      ),
      colorScheme: theme.colorScheme.copyWith(
        primary: accent,
        onPrimary: onAccent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            theme.elevatedButtonTheme.style?.copyWith(
              backgroundColor: WidgetStateProperty.all(accent),
              foregroundColor: WidgetStateProperty.all(onAccent),
            ) ??
            ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: onAccent,
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            theme.textButtonTheme.style?.copyWith(
              foregroundColor: WidgetStateProperty.all(linkInk),
            ) ??
            TextButton.styleFrom(foregroundColor: linkInk),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            theme.outlinedButtonTheme.style?.copyWith(
              foregroundColor: WidgetStateProperty.all(linkInk),
              side: WidgetStateProperty.all(BorderSide(color: linkInk)),
            ) ??
            OutlinedButton.styleFrom(
              foregroundColor: linkInk,
              side: BorderSide(color: linkInk),
            ),
      ),
      switchTheme: theme.switchTheme.copyWith(
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return theme.brightness == Brightness.dark
              ? const Color(0xFF4A4A4A)
              : const Color(0xFFCFCDC6);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return onAccent;
          return Colors.white;
        }),
      ),
      checkboxTheme: theme.checkboxTheme.copyWith(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return null;
        }),
        checkColor: WidgetStateProperty.all(onAccent),
      ),
      radioTheme: theme.radioTheme.copyWith(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return null;
        }),
      ),
      sliderTheme: theme.sliderTheme.copyWith(
        activeTrackColor: accent,
        thumbColor: accent,
      ),
      chipTheme: theme.chipTheme.copyWith(
        selectedColor: accent.withValues(alpha: 0.15),
        side: BorderSide(color: accent),
      ),
      bottomNavigationBarTheme: theme.bottomNavigationBarTheme.copyWith(
        selectedItemColor: accent,
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 2),
        ),
        // Lighter in the dark theme, so the small label stays readable.
        floatingLabelStyle: TextStyle(
          color: theme.brightness == Brightness.dark
              ? Color.lerp(accent, Colors.white, .42)
              : accent,
        ),
      ),
      textSelectionTheme: theme.textSelectionTheme.copyWith(
        cursorColor: accent,
      ),
      snackBarTheme: theme.snackBarTheme.copyWith(actionTextColor: accent),
      tabBarTheme: theme.tabBarTheme.copyWith(
        indicatorColor: accent,
        labelColor: accent,
      ),
      listTileTheme: theme.listTileTheme.copyWith(
        selectedTileColor: accent.withValues(alpha: 0.12),
      ),
      floatingActionButtonTheme: theme.floatingActionButtonTheme.copyWith(
        backgroundColor: accent,
        foregroundColor: onAccent,
      ),
      progressIndicatorTheme: theme.progressIndicatorTheme.copyWith(
        color: accent,
      ),
    );
  }

  static ButtonStyle _oneShape(ButtonStyle? style) =>
      (style ?? const ButtonStyle()).copyWith(
        shape: const WidgetStatePropertyAll(buttonShape),
      );

  /// The brand blue is too deep to read as text on the dark background.
  static ButtonStyle? _darkLinks(
    ThemeData base,
    ButtonStyle? style,
    bool contrast,
  ) {
    if (contrast || base.brightness != Brightness.dark) return style;
    final ink = Color.lerp(base.colorScheme.primary, Colors.white, .42)!;
    return (style ?? const ButtonStyle()).copyWith(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? null : ink,
      ),
    );
  }

  static ThemeData _surfaces(ThemeData base, {bool contrast = false}) {
    final scheme = base.colorScheme;
    final side = BorderSide(color: scheme.outline, width: contrast ? 2 : 1);
    RoundedRectangleBorder rounded(double radius) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );
    final overlay = contrast
        ? scheme.surface
        : (base.brightness == Brightness.dark
              ? AppColors.dialogDark
              : AppColors.dialogLight);
    return base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(
        // Puts the round back button on the page margin, as on the board.
        leadingWidth: 64,
        titleTextStyle: AppTextStyles.heading2.copyWith(
          fontSize: const WellnessTokens().headerSize,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: scheme.surface,
        shape: rounded(12),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: overlay,
        shape: rounded(24),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: overlay,
        modalBackgroundColor: overlay,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: side,
        ),
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: overlay,
        surfaceTintColor: Colors.transparent,
        shape: rounded(12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _oneShape(base.elevatedButtonTheme.style),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _oneShape(base.filledButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _oneShape(base.outlinedButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _darkLinks(
          base,
          _oneShape(base.textButtonTheme.style),
          contrast,
        ),
      ),
      // One back arrow on every platform.
      actionIconTheme: _backArrow,
      menuTheme: MenuThemeData(
        style: (base.menuTheme.style ?? const MenuStyle()).copyWith(
          backgroundColor: WidgetStatePropertyAll(overlay),
          side: WidgetStatePropertyAll(side),
        ),
      ),
      datePickerTheme: base.datePickerTheme.copyWith(
        backgroundColor: overlay,
        surfaceTintColor: Colors.transparent,
        shape: rounded(24),
      ),
      timePickerTheme: base.timePickerTheme.copyWith(
        backgroundColor: overlay,
        shape: rounded(24),
      ),
      snackBarTheme: base.snackBarTheme.copyWith(shape: rounded(16)),
    );
  }

  /// Derive after accent selection, keeping semantic foregrounds readable.
  static ThemeData highContrast(ThemeData base) {
    final dark = base.brightness == Brightness.dark;
    final surface = dark ? Colors.black : Colors.white;
    final canvas = const WellnessTokens().canvas(base.brightness, true);
    final foreground = dark ? Colors.white : Colors.black;
    final primary = base.colorScheme.primary;
    final secondary = base.colorScheme.secondary;
    final tertiary = base.colorScheme.tertiary;
    final error = base.colorScheme.error;
    Color onColor(Color color) =>
        color.computeLuminance() > .179 ? Colors.black : Colors.white;
    final onPrimary = primary.computeLuminance() > .179
        ? Colors.black
        : Colors.white;
    final scheme = base.colorScheme.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: surface,
      onPrimaryContainer: primary,
      secondary: secondary,
      onSecondary: onColor(secondary),
      secondaryContainer: surface,
      onSecondaryContainer: foreground,
      tertiary: tertiary,
      onTertiary: onColor(tertiary),
      tertiaryContainer: surface,
      onTertiaryContainer: foreground,
      surface: surface,
      surfaceDim: surface,
      surfaceBright: surface,
      surfaceContainerLowest: surface,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surface,
      surfaceContainerHighest: surface,
      onSurface: foreground,
      onSurfaceVariant: foreground,
      outline: foreground,
      outlineVariant: foreground,
      error: error,
      onError: onColor(error),
      errorContainer: surface,
      onErrorContainer: foreground,
    );
    final extension = base.extension<CozyColors>() ?? CozyColors.light;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: foreground, width: 2),
    );
    final buttonStyle = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? foreground.withValues(alpha: .6)
            : primary,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? surface : onPrimary,
      ),
    );
    return _surfaces(
      base.copyWith(
        colorScheme: scheme,
        primaryColor: primary,
        scaffoldBackgroundColor: canvas,
        canvasColor: surface,
        disabledColor: foreground.withValues(alpha: .6),
        dividerColor: foreground,
        dividerTheme: DividerThemeData(color: foreground, thickness: 2),
        textTheme: base.textTheme.apply(
          bodyColor: foreground,
          displayColor: foreground,
        ),
        primaryTextTheme: base.primaryTextTheme.apply(
          bodyColor: onPrimary,
          displayColor: onPrimary,
        ),
        iconTheme: base.iconTheme.copyWith(color: foreground),
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: canvas,
          foregroundColor: foreground,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: base.cardTheme.copyWith(
          color: surface,
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: base.dialogTheme.copyWith(backgroundColor: surface),
        bottomSheetTheme: base.bottomSheetTheme.copyWith(
          backgroundColor: surface,
        ),
        bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
          backgroundColor: surface,
          selectedItemColor: primary,
          unselectedItemColor: foreground,
        ),
        snackBarTheme: base.snackBarTheme.copyWith(
          backgroundColor: surface,
          contentTextStyle: TextStyle(color: foreground),
          actionTextColor: primary,
        ),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          fillColor: surface,
          labelStyle: TextStyle(color: foreground),
          hintStyle: TextStyle(color: foreground),
          floatingLabelStyle: TextStyle(color: primary),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: primary, width: 2),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style:
              (base.elevatedButtonTheme.style?.merge(buttonStyle) ??
                      buttonStyle)
                  .copyWith(shape: const WidgetStatePropertyAll(buttonShape)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style:
              (base.filledButtonTheme.style?.merge(buttonStyle) ?? buttonStyle)
                  .copyWith(shape: const WidgetStatePropertyAll(buttonShape)),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: primary,
            shape: buttonShape,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primary,
            side: BorderSide(color: primary, width: 2),
            shape: buttonShape,
          ),
        ),
        // One back arrow on every platform.
        actionIconTheme: _backArrow,
        chipTheme: base.chipTheme.copyWith(
          backgroundColor: surface,
          selectedColor: surface,
          labelStyle: TextStyle(color: foreground),
          side: BorderSide(color: foreground, width: 2),
        ),
        tabBarTheme: base.tabBarTheme.copyWith(
          labelColor: primary,
          unselectedLabelColor: foreground,
          indicatorColor: primary,
        ),
        progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
          color: primary,
        ),
        sliderTheme: base.sliderTheme.copyWith(
          activeTrackColor: primary,
          thumbColor: primary,
        ),
        checkboxTheme: base.checkboxTheme.copyWith(
          fillColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? primary : null,
          ),
          checkColor: WidgetStateProperty.all(onPrimary),
        ),
        radioTheme: base.radioTheme.copyWith(
          fillColor: WidgetStateProperty.all(primary),
        ),
        switchTheme: base.switchTheme.copyWith(
          trackColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? primary : surface,
          ),
          thumbColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? onPrimary : foreground,
          ),
          trackOutlineColor: WidgetStateProperty.all(foreground),
        ),
        floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
          backgroundColor: primary,
          foregroundColor: onPrimary,
        ),
        extensions: [
          for (final value in base.extensions.values)
            if (value is! CozyColors) value,
          extension.copyWith(
            calendarBg: surface,
            journalingBg: surface,
            quizBg: surface,
            crisis: extension.crisis,
            triggerLow: extension.triggerLow,
            triggerMed: extension.triggerMed,
            triggerHigh: extension.triggerHigh,
          ),
        ],
      ),
      contrast: true,
    );
  }

  static ThemeData get light => _surfaces(
    ThemeData(
      brightness: Brightness.light,
      extensions: const [CozyColors.light],
      useMaterial3: true,
      pageTransitionsTheme: _nativePageTransitions,
      cupertinoOverrideTheme: const CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: AppColors.primary,
      ),
      scaffoldBackgroundColor: const WellnessTokens().canvas(
        Brightness.light,
        false,
      ),
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.warmGreen,
        onSecondary: Colors.black,
        tertiary: AppColors.warmYellow,
        onTertiary: Colors.black,
        surface: AppColors.surfaceLight,
        surfaceDim: AppColors.surfaceLight,
        surfaceBright: AppColors.surfaceLight,
        surfaceContainerLowest: AppColors.surfaceLight,
        surfaceContainerLow: AppColors.surfaceLight,
        surfaceContainer: AppColors.surfaceLight,
        surfaceContainerHigh: AppColors.surfaceLight,
        surfaceContainerHighest: AppColors.surfaceLight,
        primaryContainer: AppColors.surfaceLight,
        secondaryContainer: AppColors.surfaceLight,
        tertiaryContainer: AppColors.surfaceLight,
        errorContainer: AppColors.surfaceLight,
        onPrimaryContainer: AppColors.textLight,
        onSecondaryContainer: AppColors.textLight,
        onTertiaryContainer: AppColors.textLight,
        onErrorContainer: AppColors.textLight,
        inversePrimary: AppColors.primary,
        inverseSurface: AppColors.surfaceDark,
        onInverseSurface: AppColors.textDark,
        surfaceTint: Colors.transparent,
        error: AppColors.crisisDanger,
        onPrimary: Colors.white,
        onSurface: AppColors.textLight,
        onSurfaceVariant: AppColors.textMutedLight,
        outline: AppColors.borderStrongLight,
        outlineVariant: AppColors.borderLight,
        onError: Colors.white,
      ),
      textTheme: AppTextStyles.getTextTheme(Brightness.light),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.navBarLight,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMutedLight,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const WellnessTokens().canvas(Brightness.light, false),
        foregroundColor: AppColors.textLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.bottomSheetLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.dialogLight,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
        space: 1,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surfaceElevatedLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.textLight,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        labelStyle: const TextStyle(color: AppColors.textLight),
        hintStyle: TextStyle(color: AppColors.textLight.withValues(alpha: 0.5)),
        floatingLabelStyle: const TextStyle(color: AppColors.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    ),
  );

  static ThemeData get dark => _surfaces(
    ThemeData(
      brightness: Brightness.dark,
      extensions: const [CozyColors.dark],
      useMaterial3: true,
      pageTransitionsTheme: _nativePageTransitions,
      cupertinoOverrideTheme: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: AppColors.primaryDark,
      ),
      scaffoldBackgroundColor: const WellnessTokens().canvas(
        Brightness.dark,
        false,
      ),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryDark,
        secondary: AppColors.warmGreen,
        onSecondary: Colors.black,
        tertiary: AppColors.warmYellow,
        onTertiary: Colors.black,
        surface: AppColors.surfaceDark,
        surfaceDim: AppColors.surfaceDark,
        surfaceBright: AppColors.surfaceElevatedDark,
        surfaceContainerLowest: AppColors.backgroundDark,
        surfaceContainerLow: AppColors.surfaceDark,
        surfaceContainer: AppColors.surfaceDark,
        surfaceContainerHigh: AppColors.surfaceElevatedDark,
        surfaceContainerHighest: AppColors.surfaceElevatedDark,
        primaryContainer: AppColors.surfaceDark,
        secondaryContainer: AppColors.surfaceDark,
        tertiaryContainer: AppColors.surfaceDark,
        errorContainer: AppColors.surfaceDark,
        onPrimaryContainer: AppColors.textDark,
        onSecondaryContainer: AppColors.textDark,
        onTertiaryContainer: AppColors.textDark,
        onErrorContainer: AppColors.textDark,
        inversePrimary: AppColors.primary,
        inverseSurface: AppColors.surfaceLight,
        onInverseSurface: AppColors.textLight,
        surfaceTint: Colors.transparent,
        error: AppColors.errorDark,
        onPrimary: Colors.white,
        onSurface: AppColors.textDark,
        onSurfaceVariant: AppColors.textMutedDark,
        outline: AppColors.borderStrongDark,
        outlineVariant: AppColors.borderDark,
        onError: Colors.black,
      ),
      textTheme: AppTextStyles.getTextTheme(Brightness.dark),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.navBarDark,
        selectedItemColor: AppColors.primaryDark,
        unselectedItemColor: AppColors.textMutedDark,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const WellnessTokens().canvas(Brightness.dark, false),
        foregroundColor: AppColors.textDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.bottomSheetDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.dialogDark,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderDark,
        thickness: 1,
        space: 1,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surfaceElevatedDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevatedDark,
        contentTextStyle: TextStyle(color: AppColors.textDark),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceDark,
        labelStyle: const TextStyle(color: AppColors.textDark),
        hintStyle: TextStyle(color: AppColors.textDark.withValues(alpha: 0.5)),
        floatingLabelStyle: const TextStyle(color: AppColors.primaryDark),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderStrongDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderStrongDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryDark, width: 2),
        ),
      ),
    ),
  );
}

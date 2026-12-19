import 'package:flutter/material.dart';
import '../../../../core/theme/wellness_tokens.dart';

/// The account tools use a quiet canvas with distinct form surfaces.
class SettingsReferenceScaffold extends StatelessWidget {
  const SettingsReferenceScaffold({super.key, this.appBar, required this.body});

  final PreferredSizeWidget? appBar;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = theme.brightness == Brightness.dark
        ? theme.scaffoldBackgroundColor
        : const WellnessTokens().canvas(
            theme.brightness,
            MediaQuery.highContrastOf(context),
          );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: MediaQuery.highContrastOf(context)
            ? colors.outline
            : colors.outlineVariant,
      ),
    );
    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: background,
        appBarTheme: theme.appBarTheme.copyWith(
          centerTitle: false,
          backgroundColor: background,
          foregroundColor: colors.onSurface,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: theme.textTheme.titleLarge?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: colors.surface,
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: colors.primary, width: 1.5),
          ),
        ),
      ),
      child: Scaffold(appBar: appBar, body: body),
    );
  }
}

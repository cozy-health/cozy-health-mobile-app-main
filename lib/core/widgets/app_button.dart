import 'package:flutter/material.dart';
import '../theme/app_text_styles.dart';
import '../theme/cozy_colors.dart';
import 'app_pressable.dart';
import '../theme/app_colors.dart';

enum AppButtonRole { primary, secondary, tertiary, destructive }

Color disabledActionBackground(ColorScheme scheme) =>
    Color.alphaBlend(scheme.onSurface.withValues(alpha: .06), scheme.surface);

Color disabledActionForeground(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return context.cozyColors.recording.controlColor(
    scheme.onSurfaceVariant,
    disabledActionBackground(scheme),
    scheme.onSurface,
    minimumContrast: 3,
  );
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isOutlined = false,
    this.role = AppButtonRole.primary,
    this.isLoading = false,
    this.loadingText,
    this.width,
    this.padding,
    this.trailingIcon,
    this.labelStyle,
    this.disabledHint,
  });

  final String text;
  final String? loadingText;
  final String? disabledHint;
  final VoidCallback? onPressed;
  final bool isOutlined, isLoading;
  final AppButtonRole role;
  final double? width;
  final EdgeInsetsGeometry? padding;
  final IconData? trailingIcon;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final w = context.cozyColors.wellness;
    final enabled = onPressed != null && !isLoading;
    final tokens = context.cozyColors;
    final effectiveRole = isOutlined ? AppButtonRole.secondary : role;
    final outlined = effectiveRole == AppButtonRole.secondary;
    final tertiary = effectiveRole == AppButtonRole.tertiary;
    final destructive = effectiveRole == AppButtonRole.destructive;
    final active = enabled || isLoading;
    final ink = destructive
        ? tokens.recording.controlColor(
            c.onError,
            c.error,
            c.error.computeLuminance() > .179 ? Colors.black : Colors.white,
          )
        : outlined || tertiary
        ? tokens.recording.controlColor(c.primary, c.surface, c.onSurface)
        : c.onPrimary;
    final foreground = active ? ink : disabledActionForeground(context);
    final button = SizedBox(
      width: width ?? double.infinity,
      child: AppPressable(
        label: isLoading ? (loadingText ?? '$text. Loading') : text,
        onPressed: enabled ? onPressed : null,
        child: Container(
          constraints: BoxConstraints(
            minHeight: padding == null && !tertiary ? w.buttonHeight : w.touch,
          ),
          padding: padding ?? EdgeInsets.all(w.gap),
          decoration: BoxDecoration(
            color: tertiary
                ? Colors.transparent
                : !active
                ? disabledActionBackground(c)
                : outlined
                ? c.surface
                : (destructive
                      ? c.error
                      : c.primary == AppColors.primary
                      ? w.actionBlue
                      : c.primary),
            borderRadius: BorderRadius.circular(w.buttonRadius),
            border: outlined || MediaQuery.highContrastOf(context)
                ? Border.all(color: active && outlined ? ink : c.outline)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: w.sectionSpacing,
                  height: w.sectionSpacing,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(foreground),
                  ),
                ),
                SizedBox(width: w.contentGap),
              ],
              Flexible(
                child: Text(
                  isLoading ? (loadingText ?? 'Loading...') : text,
                  textAlign: TextAlign.center,
                  style:
                      (labelStyle ??
                              (tertiary
                                  ? AppTextStyles.buttonSmall
                                  : AppTextStyles.buttonText))
                          .copyWith(color: foreground),
                ),
              ),
              if (!isLoading && trailingIcon != null) ...[
                SizedBox(width: w.small),
                Icon(trailingIcon, size: w.actionIcon, color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
    final hint = disabledHint;
    if (enabled || isLoading || hint == null) return button;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        button,
        SizedBox(height: w.small),
        Text(hint, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

import '../../../../core/widgets/motion_widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:pinput/pinput.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../gen/assets.gen.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/utils/motion.dart';

enum AuthMessageType { hint, error, success, warning }

class AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? eyebrow;
  final List<Widget> children;
  final bool showBack;
  final Widget? footer;
  final VoidCallback? onBack;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    this.eyebrow,
    required this.children,
    this.showBack = true,
    this.footer,
    this.onBack,
    this.pinFooter = false,
  });

  /// Keeps the footer at the bottom of the screen while the keyboard is down.
  final bool pinFooter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final w = context.cozyColors.wellness;
    final canvas = w.canvas(
      theme.brightness,
      MediaQuery.highContrastOf(context),
    );
    final ink = wellnessAccentInk(context, background: canvas);
    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: w.onboardingContentWidth,
                  ),
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      w.page,
                      w.gap,
                      w.page,
                      w.section,
                    ),
                    child: AutofillGroup(
                      onDisposeAction: AutofillContextAction.cancel,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showBack)
                            IconButton(
                              onPressed: onBack ?? () => context.pop(),
                              tooltip: 'Back',
                              icon: Icon(Icons.arrow_back),
                              color: colorScheme.onSurface,
                              padding: EdgeInsets.zero,
                              style: IconButton.styleFrom(
                                backgroundColor: colorScheme.surface,
                                shape: CircleBorder(
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                              ),
                              constraints: BoxConstraints(
                                minWidth: w.touch,
                                minHeight: w.touch,
                              ),
                            )
                          else
                            SizedBox(height: w.touch),
                          SizedBox(
                            height: eyebrow != null ? w.small : w.section,
                          ),
                          if (eyebrow != null) ...[
                            Text(
                              eyebrow!,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            SizedBox(height: w.small),
                          ],
                          Text(
                            title,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontSize: 26,
                              height: 1.25,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            SizedBox(height: w.tight),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          SizedBox(height: w.contentGap),
                          ...children,
                          if (footer != null && !pinFooter) ...[
                            SizedBox(height: w.section),
                            Center(child: footer!),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (pinFooter &&
                footer != null &&
                MediaQuery.viewInsetsOf(context).bottom == 0)
              Padding(
                padding: EdgeInsets.only(bottom: w.contentGap),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

class AuthTextField extends StatefulWidget {
  final String label;
  final String? hint;
  final bool labelInside;
  final String? helper;
  final String? error;
  final String? success;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscure;
  final int? maxLength;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  const AuthTextField({
    super.key,
    required this.label,
    this.hint,
    this.labelInside = false,
    required this.controller,
    this.helper,
    this.error,
    this.success,
    this.keyboardType,
    this.obscure = false,
    this.maxLength,
    this.enabled = true,
    this.onChanged,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fieldFill = colorScheme.surface;
    final hasError = widget.error != null;
    final hasSuccess = widget.success != null && !hasError;
    final borderColor = hasError
        ? Theme.of(context).colorScheme.error
        : _focusNode.hasFocus
        ? colorScheme.primary
        : colorScheme.outline;
    final message = widget.error ?? widget.success ?? widget.helper;
    final messageType = hasError
        ? AuthMessageType.error
        : hasSuccess
        ? AuthMessageType.success
        : AuthMessageType.hint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.labelInside) ...[
          AnimatedDefaultTextStyle(
            duration: shouldReduceMotion(context)
                ? Duration.zero
                : context.cozyColors.wellness.transition,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              fontSize: 13,
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
            child: Text(widget.label),
          ),
          const SizedBox(height: 6),
        ],
        Shake(
          error: widget.error,
          child: AnimatedContainer(
            duration: shouldReduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 60),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fieldFill,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                    hasError ||
                        _focusNode.hasFocus ||
                        MediaQuery.highContrastOf(context)
                    ? borderColor
                    : context.cozyColors.recording.controlColor(
                        colorScheme.outlineVariant,
                        fieldFill,
                        colorScheme.onSurfaceVariant,
                        minimumContrast: 3,
                      ),
                width: 1,
              ),
            ),
            child: TextField(
              autofillHints: widget.autofillHints,
              maxLength: widget.maxLength,
              autocorrect:
                  !widget.obscure &&
                  widget.keyboardType != TextInputType.emailAddress,
              enableSuggestions:
                  !widget.obscure &&
                  widget.keyboardType != TextInputType.emailAddress,
              textInputAction: widget.textInputAction,
              onSubmitted:
                  widget.onSubmitted ??
                  (_) {
                    if (widget.textInputAction == TextInputAction.next) {
                      FocusScope.of(context).nextFocus();
                    } else {
                      _focusNode.unfocus();
                    }
                  },
              onTapOutside: (_) => _focusNode.unfocus(),
              scrollPadding: const EdgeInsets.all(48),
              controller: widget.controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              keyboardType: widget.keyboardType,
              obscureText: widget.obscure && _obscure,
              onChanged: widget.onChanged,
              style: AppTextStyles.body1.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  color: context.cozyColors.recording.controlColor(
                    colorScheme.onSurfaceVariant,
                    fieldFill,
                    colorScheme.onSurface,
                  ),
                ),
                labelText: widget.labelInside ? widget.label : null,
                floatingLabelBehavior: widget.labelInside
                    ? FloatingLabelBehavior.always
                    : FloatingLabelBehavior.auto,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                suffixIcon: widget.obscure
                    ? IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.textMutedDark
                              : AppColors.textMutedLight,
                          size: 20,
                        ),
                      )
                    : hasSuccess
                    ? Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                        size: 18,
                      )
                    : hasError
                    ? Icon(
                        Icons.error,
                        color: Theme.of(context).colorScheme.error,
                        size: 18,
                      )
                    : null,
              ),
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: shouldReduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          child: message == null
              ? const SizedBox(height: 0)
              : Padding(
                  key: ValueKey(message),
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(
                    liveRegion: hasError,
                    child: InlineMessage(type: messageType, text: message),
                  ),
                ),
        ),
      ],
    );
  }
}

class InlineMessage extends StatelessWidget {
  final AuthMessageType type;
  final String text;

  const InlineMessage({super.key, required this.type, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preferredColor = switch (type) {
      AuthMessageType.error => Theme.of(context).colorScheme.error,
      AuthMessageType.success => AppColors.success,
      AuthMessageType.warning => AppColors.warning,
      AuthMessageType.hint => theme.colorScheme.onSurfaceVariant,
    };
    final color = context.cozyColors.recording.controlColor(
      preferredColor,
      theme.scaffoldBackgroundColor,
      theme.colorScheme.onSurface,
    );
    final icon = switch (type) {
      AuthMessageType.error => Icons.close,
      AuthMessageType.success => Icons.check,
      AuthMessageType.warning => Icons.warning_amber_rounded,
      AuthMessageType.hint => Icons.info_outline,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (type != AuthMessageType.hint) ...[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.body2.copyWith(color: color, height: 1.35),
          ),
        ),
      ],
    );
  }
}

class AuthLogoMark extends StatelessWidget {
  final double size;

  const AuthLogoMark({super.key, this.size = 120});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size + 80,
          height: size + 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                Theme.of(context).colorScheme.primary.withValues(alpha: 0),
              ],
            ),
          ),
        ),
        SvgPicture.asset(Assets.svg.logo, width: size, height: size),
      ],
    );
  }
}

class LegalFooter extends StatelessWidget {
  const LegalFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final ink = wellnessAccentInk(
      context,
      background: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
    );
    Widget link(String label, String route) => TextButton(
      style: TextButton.styleFrom(
        foregroundColor: ink,
        minimumSize: Size(w.touch, w.touch),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        textStyle: theme.textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: () => context.push(route),
      child: Text(label),
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      children: [
        Text('By continuing, you agree to our ', style: muted),
        link('Terms', '/legal/terms'),
        Text(' and ', style: muted),
        link('Privacy Policy', '/legal/privacy'),
      ],
    );
  }
}

class AuthFooterLink extends StatelessWidget {
  final String text;
  final String action;
  final VoidCallback onTap;

  const AuthFooterLink({
    super.key,
    required this.text,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final ink = wellnessAccentInk(
      context,
      background: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
    );
    return TextButton(
      style: TextButton.styleFrom(minimumSize: Size(w.touch, w.touch)),
      onPressed: onTap,
      child: Text.rich(
        TextSpan(
          text: '$text ',
          children: [
            TextSpan(
              text: action,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.textMutedDark
              : AppColors.textMutedLight,
        ),
      ),
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final String? loadingText;

  const AuthPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.loadingText,
    this.disabledHint,
  });

  final String? disabledHint;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: AppButton(
        text: text,
        onPressed: onPressed,
        disabledHint: disabledHint,
        isLoading: isLoading,
        isOutlined: isOutlined,
        loadingText: loadingText,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
}

class AuthOtpInput extends StatelessWidget {
  final TextEditingController controller;
  final bool hasError;

  const AuthOtpInput({
    super.key,
    required this.controller,
    this.hasError = false,
    this.enabled = true,
  });

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    PinTheme theme(Color color, double width) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return PinTheme(
        width: 48,
        height: 56,
        textStyle: AppTextStyles.heading2.copyWith(
          color: hasError
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.surfaceElevatedDark
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color, width: width),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = ((constraints.maxWidth - 40) / 6).clamp(24.0, 48.0);
        return Pinput(
          controller: controller,
          length: 6,
          enabled: enabled,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          separatorBuilder: (_) => const SizedBox(width: 8),
          defaultPinTheme: theme(
            hasError
                ? Theme.of(context).colorScheme.error
                : context.cozyColors.recording.controlColor(
                    Theme.of(context).colorScheme.outline,
                    Theme.of(context).colorScheme.surface,
                    Theme.of(context).colorScheme.onSurfaceVariant,
                    minimumContrast: 3,
                  ),
            1,
          ).copyWith(width: cellWidth),
          focusedPinTheme: theme(
            hasError
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.primary,
            2,
          ).copyWith(width: cellWidth),
          errorPinTheme: theme(
            Theme.of(context).colorScheme.error,
            2,
          ).copyWith(width: cellWidth),
          onCompleted: (_) {},
        );
      },
    );
  }
}

class AuthSelectionRow extends StatelessWidget {
  const AuthSelectionRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.links,
  });

  /// Words inside [label] that open a document. With links, the box toggles
  /// and the links stay separately reachable.
  final Map<String, VoidCallback>? links;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final c = Theme.of(context).colorScheme;
    final toggle = onChanged == null ? null : () => onChanged!(!value);
    final box = Container(
      width: w.actionIcon,
      height: w.actionIcon,
      decoration: BoxDecoration(
        color: value ? c.primary : c.surface,
        border: Border.all(
          color: value
              ? c.primary
              : onChanged == null
              ? c.outlineVariant
              : c.onSurfaceVariant,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(w.tight),
      ),
      child: value
          ? Icon(Icons.check, size: w.actionIcon, color: c.onPrimary)
          : null,
    );
    if (links case final targets?) {
      return Row(
        children: [
          Semantics(
            checked: value,
            child: AppPressable(
              label: label,
              onPressed: toggle,
              child: SizedBox.square(
                dimension: w.touch,
                child: Align(alignment: Alignment.centerLeft, child: box),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: toggle,
              child: _LinkedLabel(label: label, links: targets),
            ),
          ),
        ],
      );
    }
    return Semantics(
      checked: value,
      child: AppPressable(
        label: subtitle == null ? label : '$label. $subtitle',
        onPressed: onChanged == null ? null : () => onChanged!(!value),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: w.touch),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              box,
              SizedBox(width: w.contentGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodyMedium),
                    if (subtitle case final detail?)
                      Text(
                        detail,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkedLabel extends StatefulWidget {
  const _LinkedLabel({required this.label, required this.links});
  final String label;
  final Map<String, VoidCallback> links;
  @override
  State<_LinkedLabel> createState() => _LinkedLabelState();
}

class _LinkedLabelState extends State<_LinkedLabel> {
  late final Map<String, TapGestureRecognizer> _taps = {
    for (final word in widget.links.keys)
      word: TapGestureRecognizer()..onTap = () => widget.links[word]?.call(),
  };

  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = context.cozyColors.wellness;
    final ink = wellnessAccentInk(
      context,
      background: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
    );
    final spans = <InlineSpan>[];
    widget.label.splitMapJoin(
      RegExp(_taps.keys.map(RegExp.escape).join('|')),
      onMatch: (match) {
        final word = match[0] ?? '';
        spans.add(
          TextSpan(
            text: word,
            recognizer: _taps[word],
            style: TextStyle(color: ink, fontWeight: FontWeight.w600),
          ),
        );
        return '';
      },
      onNonMatch: (text) {
        spans.add(TextSpan(text: text));
        return '';
      },
    );
    return Text.rich(
      TextSpan(children: spans),
      style: theme.textTheme.bodyMedium,
    );
  }
}

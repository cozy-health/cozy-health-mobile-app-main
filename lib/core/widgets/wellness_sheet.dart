import 'dart:async';
import '../storage/token_storage.dart';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/cozy_colors.dart';
import '../utils/haptics.dart';
import 'app_pressable.dart';
import 'wellness_panel.dart';
import '../utils/motion.dart';

Future<T?> showWellnessSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  final theme = Theme.of(context);
  final reduced = shouldReduceMotion(context);
  final w = context.cozyColors.wellness;
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(w.sheetRadius)),
  );
  Widget content(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: builder(context),
  );
  if (theme.platform == TargetPlatform.iOS && !reduced) {
    return showCupertinoModalPopup<T>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: dismissible,
      semanticsDismissible: dismissible,
      builder: (context) => SafeArea(
        bottom: false,
        child: Material(
          shape: shape,
          color: theme.colorScheme.surface,
          clipBehavior: Clip.antiAlias,
          child: content(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: dismissible,
    sheetAnimationStyle: reduced ? AnimationStyle.noAnimation : null,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: theme.colorScheme.surface,
    barrierColor: theme.colorScheme.scrim.withValues(alpha: .32),
    shape: shape,
    clipBehavior: Clip.antiAlias,
    builder: content,
  );
}

/// Centred task dialog using the same tokens and scroll behavior as sheets.
Future<T?> showWellnessDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
  double maxWidth = 560,
}) => showDialog<T>(
  context: context,
  barrierDismissible: dismissible,
  animationStyle: shouldReduceMotion(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (context) => Dialog(
    insetPadding: EdgeInsets.all(context.cozyColors.wellness.gap),
    constraints: BoxConstraints(maxWidth: maxWidth),
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(context.cozyColors.wellness.radius),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    clipBehavior: Clip.antiAlias,
    child: _SessionDialogScope(builder: builder),
  ),
);

class _SessionDialogScope extends StatefulWidget {
  const _SessionDialogScope({required this.builder});
  final WidgetBuilder builder;
  @override
  State<_SessionDialogScope> createState() => _SessionDialogScopeState();
}

class _SessionDialogScopeState extends State<_SessionDialogScope> {
  StreamSubscription<void>? _clearing, _changes;
  bool _ended = false;
  @override
  void initState() {
    super.initState();
    _clearing = TokenStorage.sessionClearing.listen((_) => _end());
    _changes = TokenStorage.sessionChanges.listen((_) => _end());
  }

  void _end() {
    if (!mounted || _ended) return;
    setState(() => _ended = true);
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  void dispose() {
    _clearing?.cancel();
    _changes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ended ? const SizedBox.shrink() : widget.builder(context);
}

/// The task uses one scroll view and keeps its header and footer visible when space allows.
class WellnessSheet extends StatelessWidget {
  const WellnessSheet({
    super.key,
    required this.title,
    required this.children,
    this.onClose,
    this.closeIcon = Icons.close_rounded,
    this.showClose = true,
    this.busy = false,
    this.controller,
    this.footer,
  });
  final Widget? footer;
  final ScrollController? controller;
  final String title;
  final List<Widget> children;
  final VoidCallback? onClose;
  final IconData closeIcon;
  final bool showClose;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness, c = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !busy,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final available = box.hasBoundedHeight
                ? box.maxHeight
                : MediaQuery.sizeOf(context).height -
                      MediaQuery.viewInsetsOf(context).bottom;
            final height = math.max(0.0, available * .9);
            final titleStyle = Theme.of(context).textTheme.titleLarge!.copyWith(
              fontSize: w.sheetHeading,
              fontWeight: FontWeight.w600,
              height: 1.3,
            );
            final scaler = MediaQuery.textScalerOf(context);
            final width = math.min(box.maxWidth, 560.0);
            final titleMeasure =
                TextPainter(
                  text: TextSpan(text: title, style: titleStyle),
                  textDirection: Directionality.of(context),
                  textScaler: scaler,
                )..layout(
                  maxWidth: math.max(
                    0.0,
                    width - 2 * w.page - w.touch - w.small,
                  ),
                );
            // A sheet with no title and no close button needs no header row.
            final bare = title.isEmpty && !showClose;
            final headerHeight = bare
                ? 0.0
                : math.max(w.touch, titleMeasure.height + w.small) +
                      2 * w.small;
            titleMeasure.dispose();
            final largeText = scaler.scale(w.label) > w.label + w.small;
            final scrollHeader = height - headerHeight < 2 * w.touch;
            final scrollFooter =
                scrollHeader || height < w.touch * (largeText ? 8 : 5);
            final Widget header = bare
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      w.page,
                      w.small,
                      w.page,
                      w.small,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: w.small),
                            child: Semantics(
                              header: true,
                              child: Text(title, style: titleStyle),
                            ),
                          ),
                        ),
                        if (showClose) ...[
                          SizedBox(width: w.small),
                          Tooltip(
                            message: 'Close',
                            excludeFromSemantics: true,
                            child: AppPressable(
                              key: const ValueKey('wellness-sheet-close'),
                              label: 'Close $title',
                              onPressed: busy
                                  ? null
                                  : onClose ?? () => Navigator.pop(context),
                              child: SizedBox.square(
                                dimension: w.touch,
                                child: Icon(closeIcon, color: c.onSurface),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
            final foot = footer == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: w.page,
                      vertical: w.small,
                    ),
                    child: footer!,
                  );
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height, maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!scrollHeader) header,
                  Flexible(
                    child: SingleChildScrollView(
                      controller: controller,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (scrollHeader) header,
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              w.page,
                              0,
                              w.page,
                              w.page,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: children,
                            ),
                          ),
                          if (scrollFooter) foot,
                        ],
                      ),
                    ),
                  ),
                  if (!scrollFooter) foot,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class WellnessSheetOption extends StatelessWidget {
  const WellnessSheetOption({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.subtitle,
    this.selected,
    this.destructive = false,
    this.outlined = true,
  });
  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool? selected;
  final bool destructive;
  final bool outlined;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context),
        c = t.colorScheme,
        w = context.cozyColors.wellness;
    final ink = destructive
        ? context.cozyColors.recording.controlColor(
            c.error,
            c.surface,
            c.onSurface,
          )
        : wellnessAccentInk(context);
    return Padding(
      padding: EdgeInsets.only(bottom: w.sheetRowGap),
      child: AppPressable(
        label: subtitle == null ? label : '$label. $subtitle',
        selected: selected,
        onPressed: onPressed,
        child: Container(
          constraints: BoxConstraints(minHeight: w.touch),
          padding: EdgeInsets.symmetric(
            horizontal: w.label,
            vertical: w.sheetRowGap,
          ),
          decoration: BoxDecoration(
            color: selected == true ? w.accentPanel(c) : c.surface,
            border: outlined
                ? Border.all(color: selected == true ? ink : c.outlineVariant)
                : null,
            borderRadius: BorderRadius.circular(w.tileRadius),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: ink),
                SizedBox(width: w.contentGap),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: t.textTheme.titleMedium?.copyWith(
                        fontSize: w.sheetLabel,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                        color: destructive ? ink : c.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: w.tight),
                      Text(
                        subtitle!,
                        style: t.textTheme.bodyMedium?.copyWith(
                          fontSize: w.sheetCaption,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected == true) ...[
                SizedBox(width: w.small),
                Icon(Icons.check_rounded, color: ink),
              ] else if (selected == null) ...[
                SizedBox(width: w.small),
                Icon(Icons.chevron_right_rounded, color: c.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class WellnessDestructiveAction extends StatelessWidget {
  const WellnessDestructiveAction({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme, w = context.cozyColors.wellness;
    // White on red reads the same in light and dark.
    final highContrast = MediaQuery.highContrastOf(context);
    final fill = highContrast ? c.error : AppColors.crisisDanger;
    final foreground = highContrast ? c.onError : Colors.white;
    return AppPressable(
      label: label,
      onPressed: onPressed,
      child: Container(
        alignment: Alignment.center,
        constraints: BoxConstraints(minHeight: w.buttonHeight),
        padding: EdgeInsets.all(w.contentGap),
        decoration: BoxDecoration(
          color: onPressed == null ? c.surface : fill,
          border: onPressed == null || highContrast
              ? Border.all(color: c.outlineVariant)
              : null,
          borderRadius: BorderRadius.circular(w.buttonRadius),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: onPressed == null ? c.onSurfaceVariant : foreground,
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmWellnessAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String cancel = 'Cancel',
  bool destructive = true,
  void Function(Route<dynamic>?)? onRoute,
}) async {
  void confirm(BuildContext context) {
    if (destructive) AppHaptics.warning();
    Navigator.pop(context, true);
  }

  final platform = Theme.of(context).platform;
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    final result = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) {
        onRoute?.call(ModalRoute.of(context));
        return _SessionDialogScope(
          builder: (context) => AlertDialog.adaptive(
            title: Text(title),
            content: Text(message),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context, false),
                child: Text(cancel),
              ),
              CupertinoDialogAction(
                isDestructiveAction: destructive,
                isDefaultAction: !destructive,
                onPressed: () => confirm(context),
                child: Text(action),
              ),
            ],
          ),
        );
      },
    );
    return result == true;
  }
  final result = await showWellnessDialog<bool>(
    context: context,
    maxWidth: context.cozyColors.wellness.confirmationWidth,
    builder: (context) {
      onRoute?.call(ModalRoute.of(context));
      return WellnessSheet(
        title: title,
        showClose: false,
        children: [
          Text(message),
          SizedBox(height: context.cozyColors.wellness.gap),
          if (destructive)
            WellnessDestructiveAction(
              label: action,
              onPressed: () => confirm(context),
            )
          else
            WellnessAction(
              label: action,
              filled: true,
              onPressed: () => confirm(context),
            ),
          SizedBox(height: context.cozyColors.wellness.small),
          WellnessAction(
            label: cancel,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      );
    },
  );
  return result == true;
}

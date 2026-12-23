import 'package:flutter/material.dart';

import '../theme/app_surface.dart';

/// The app's one pop-up layout: full-width stacked buttons, like its sheets.
class CozyDialog extends StatelessWidget {
  const CozyDialog({
    super.key,
    this.title,
    this.content,
    this.actions = const [],
    this.scrollable = false,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget> actions;
  final bool scrollable;

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Theme.of(context).dialogTheme.backgroundColor,
    shape: AppSurface.shape(context, BorderRadius.circular(24)),
    scrollable: scrollable,
    title: title == null
        ? null
        : SizedBox(width: double.maxFinite, child: title),
    content: content,
    actions: actions.isEmpty
        ? null
        : [
            SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                // The answer sits on top, the way out below it.
                verticalDirection: VerticalDirection.up,
                spacing: 8,
                children: [
                  for (final (index, action) in actions.indexed)
                    if (actions.length > 1 && index == actions.length - 1)
                      _primary(context, action)
                    else
                      action,
                ],
              ),
            ),
          ],
  );

  /// Fills the main answer. A red answer stays red.
  static Widget _primary(BuildContext context, Widget action) {
    if (action is! TextButton) return action;
    final colors = Theme.of(context).colorScheme;
    final own = action.style?.foregroundColor?.resolve(const {});
    return FilledButton(
      key: action.key,
      autofocus: action.autofocus,
      onPressed: action.onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: own ?? colors.primary,
        foregroundColor: own == colors.error
            ? colors.onError
            : colors.onPrimary,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: action.child,
    );
  }
}

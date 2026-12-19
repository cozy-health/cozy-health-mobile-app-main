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
    title: title,
    content: content,
    actions: actions.isEmpty
        ? null
        : [
            SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: actions,
              ),
            ),
          ],
  );
}

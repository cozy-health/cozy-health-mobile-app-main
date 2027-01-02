import 'package:flutter/material.dart';

import 'cozy_adaptive_layout.dart';

/// A page whose content sits in the space above actions pinned to the bottom.
/// On short screens or with large text the actions scroll with the content.
class PinnedPage extends StatelessWidget {
  const PinnedPage({super.key, required this.body, required this.footer});
  final Widget body, footer;

  /// One side of a bent or hinged screen: centred, scrolling if it must.
  Widget _pane(Widget child) => CustomScrollView(
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: child,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // A half-bent or hinged screen: content goes on one side of the fold and
    // the actions on the other, so nothing sits on the bend.
    final fold = CozyDuoLayout.separatingFold(context);
    if (fold != null) {
      final actions = _pane(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [footer],
        ),
      );
      return SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screen = MediaQuery.sizeOf(context);
            if (fold.height >= fold.width) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: fold.left, child: _pane(body)),
                  SizedBox(width: fold.width),
                  Expanded(child: actions),
                ],
              );
            }
            // The page starts below the app bar, so measure from its bottom.
            final above =
                (fold.top -
                        (screen.height -
                            constraints.maxHeight -
                            MediaQuery.paddingOf(context).bottom))
                    .clamp(0.0, constraints.maxHeight);
            return Column(
              children: [
                SizedBox(height: above, child: _pane(body)),
                SizedBox(height: fold.height),
                Expanded(child: actions),
              ],
            );
          },
        ),
      );
    }
    final inline =
        MediaQuery.sizeOf(context).height < 640 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final pinned = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: footer,
    );
    return CozyContentWidth(
      maxWidth: 600,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                            child: body,
                          ),
                        ),
                        if (inline) pinned,
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!inline) pinned,
          ],
        ),
      ),
    );
  }
}

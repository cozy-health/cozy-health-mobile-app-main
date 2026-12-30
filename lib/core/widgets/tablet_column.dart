import 'package:flutter/material.dart';

import 'cozy_adaptive_layout.dart';

/// Screens that lay out their own columns and need the whole tablet.
const _fullWidth = {'home', 'journal', 'communityHub', 'activity', 'provider'};

/// On a tablet, shows a pushed page as a centred column instead of stretching
/// a phone layout from edge to edge.
Widget tabletColumn(
  PageRoute<dynamic> route,
  BuildContext context,
  Widget page,
) {
  final media = MediaQuery.of(context);
  // Strictly over 600, so the smallest tablets and split screens stay as they are.
  if (media.size.shortestSide <= 600 ||
      // A camera cutout is also a display feature, so only a fold counts.
      CozyDuoLayout.separatingFold(context) != null ||
      _fullWidth.contains(route.settings.name)) {
    return page;
  }
  const width = 600.0;
  return ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: Center(
      child: SizedBox(
        width: width,
        // Full height, or a page that only fills its parent shrinks to nothing.
        height: double.infinity,
        child: MediaQuery(
          data: media.copyWith(size: Size(width, media.size.height)),
          child: page,
        ),
      ),
    ),
  );
}

/// The platform's own page transition, with [tabletColumn] around the page.
class TabletColumnTransitions extends PageTransitionsBuilder {
  const TabletColumnTransitions(this.platform);
  final PageTransitionsBuilder platform;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      platform.delegatedTransition;
  @override
  Duration get transitionDuration => platform.transitionDuration;
  @override
  Duration get reverseTransitionDuration => platform.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => platform.buildTransitions<T>(
    route,
    context,
    animation,
    secondaryAnimation,
    tabletColumn(route, context, child),
  );
}

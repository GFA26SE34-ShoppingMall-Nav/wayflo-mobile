import 'package:flutter/material.dart';

import 'continuous_page_background.dart';

/// Places the route canvas inside the platform transition, so transparent
/// scaffolds cannot expose the previous route's text or controls.
class WayFloPageTransitionsBuilder extends PageTransitionsBuilder {
  const WayFloPageTransitionsBuilder(this.delegate);

  final PageTransitionsBuilder delegate;

  @override
  Duration get transitionDuration => delegate.transitionDuration;

  @override
  Duration get reverseTransitionDuration => delegate.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      delegate.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => delegate.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    ContinuousPageBackground(force: true, child: child),
  );
}

PageTransitionsTheme wayFloPageTransitions(PageTransitionsTheme base) =>
    PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: base.builders[platform] is WayFloPageTransitionsBuilder
              ? base.builders[platform]!
              : WayFloPageTransitionsBuilder(
                  base.builders[platform] ?? const ZoomPageTransitionsBuilder(),
                ),
      },
    );

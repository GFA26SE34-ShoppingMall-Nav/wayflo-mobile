import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';

/// Store and building pages use the same non-map artwork as Splash.
class StoreCatalogBackdrop extends StatelessWidget {
  const StoreCatalogBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ContinuousPageBackground.active(context)
      ? child
      : Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(
              child: ExcludeSemantics(
                child: Image(
                  image: AssetImage(
                    'assets/backgrounds/entry/app-soft-blue-portrait.png',
                  ),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
            child,
          ],
        );
}

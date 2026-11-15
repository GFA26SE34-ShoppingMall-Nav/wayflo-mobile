import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

class BuildingSkyBackground extends StatelessWidget {
  const BuildingSkyBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              WayFloTokens.successFill,
              WayFloTokens.bgTint,
              WayFloTokens.successFill,
            ],
            stops: [0, .48, 1],
          ),
        ),
      ),
      child,
    ],
  );
}

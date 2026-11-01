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
            colors: [Color(0xFFD8EDFF), Color(0xFFF0F8FF), Color(0xFFDFEFFF)],
            stops: [0, .48, 1],
          ),
        ),
      ),
      child,
    ],
  );
}

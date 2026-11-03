import 'dart:ui';

import 'package:flutter/material.dart';

/// Map-safe approximation of Apple's translucent material.
///
/// Android platform views (including native map views) are not guaranteed to
/// participate in Flutter's backdrop blur. The layered tint and edge sheen
/// keep the material readable and glass-like even when blur is unavailable.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    required this.borderRadius,
    this.blurSigma = 20,
    this.tint,
    this.shadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tint;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final baseTint = tint ?? const Color(0xFFF4F8FF);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: Color(0x180B2447),
                  blurRadius: 26,
                  offset: Offset(0, 10),
                ),
                BoxShadow(
                  color: Color(0x12FFFFFF),
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: borderRadius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: .88),
                      baseTint.withValues(alpha: .78),
                      const Color(0xFFE7F1FF).withValues(alpha: .72),
                    ],
                    stops: const [0, .52, 1],
                  ),
                ),
                child: child,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: borderRadius,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .86),
                        width: 1,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: .18),
                          Colors.transparent,
                          const Color(0xFFB8D8FF).withValues(alpha: .10),
                        ],
                        stops: const [0, .45, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

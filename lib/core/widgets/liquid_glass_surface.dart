import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

/// Controls blur and platform pointer interception for glass surfaces.
class LiquidGlassPerformanceScope extends InheritedWidget {
  const LiquidGlassPerformanceScope({
    super.key,
    required this.allowBackdropBlur,
    this.interceptPointers = true,
    required super.child,
  });

  final bool allowBackdropBlur;
  final bool interceptPointers;

  /// Flutter-only screens can skip UIKit glass layers when sheets animate.
  static bool preferFlutterOnly(BuildContext context) =>
      !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;

  static bool interceptsPointers(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<LiquidGlassPerformanceScope>()
          ?.interceptPointers ??
      true;

  static bool allowsBackdropBlur(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<LiquidGlassPerformanceScope>()
          ?.allowBackdropBlur ??
      (Theme.of(context).platform != TargetPlatform.android);

  @override
  bool updateShouldNotify(LiquidGlassPerformanceScope oldWidget) =>
      allowBackdropBlur != oldWidget.allowBackdropBlur ||
      interceptPointers != oldWidget.interceptPointers;
}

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
    this.boxShadow,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tint;
  final bool shadow;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final baseTint = tint ?? WayFloTokens.bgTint;
    // On web a platform view (the 3D iframe) would swallow clicks on glass controls above it.
    return PointerInterceptor(
      intercepting: LiquidGlassPerformanceScope.interceptsPointers(context),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: shadow
              ? boxShadow ??
                    const [
                      BoxShadow(
                        color: WayFloTokens.shadowFloating,
                        blurRadius: 26,
                        offset: Offset(0, 10),
                      ),
                      BoxShadow(
                        color: WayFloTokens.glassHighlight,
                        blurRadius: 8,
                        offset: Offset(0, -2),
                      ),
                    ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            enabled: LiquidGlassPerformanceScope.allowsBackdropBlur(context),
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
                        WayFloTokens.bgPrimary.withValues(alpha: .88),
                        baseTint.withValues(alpha: .78),
                        WayFloTokens.selectedFill.withValues(alpha: .72),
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
                          color: WayFloTokens.bgPrimary.withValues(alpha: .86),
                          width: 1,
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            WayFloTokens.bgPrimary.withValues(alpha: .18),
                            WayFloTokens.transparent,
                            WayFloTokens.lightAccent.withValues(alpha: .10),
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
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Compatibility adapter: old call sites cannot reintroduce pills or old colors.
abstract final class SkyVisuals {
  static const primaryGradient = WfDashButtons.primary;
  static const secondaryGradient = WfDashButtons.secondary;
  static const pageGradient = LinearGradient(
    colors: [
      WfDashColors.tint50,
      WfDashColors.tint100,
      WfDashColors.background,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const cardShadow = WfDashShadows.card;
  static const floatingShadow = WfDashOverlays.floatingShadow;
  static BoxDecoration surface({
    double radius = WfDashRadius.base,
    Color? color,
    bool floating = false,
    bool featured = false,
  }) => DashVisitorVisuals.surface(
    color: color,
    floating: floating,
    featured: featured,
  );
  static ButtonStyle actionStyle({
    bool secondary = false,
    bool danger = false,
    String? fontFamily,
  }) => DashVisitorVisuals.actionStyle(
    secondary: secondary,
    danger: danger,
    fontFamily: fontFamily,
  );
}

class SkyPress extends StatefulWidget {
  const SkyPress({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<SkyPress> createState() => _SkyPressState();
}

class _SkyPressState extends State<SkyPress> {
  bool _pressed = false;
  void _set(bool value) {
    if (mounted && _pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 1,
        end:
            widget.enabled &&
                _pressed &&
                !MediaQuery.disableAnimationsOf(context)
            ? WfDashButtons.pressedScale
            : 1,
      ),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _pressed
          ? const Duration(milliseconds: 65)
          : WfDashMotion.fast,
      curve: WfDashMotion.easeOut,
      builder: (_, scale, child) =>
          Transform.scale(scale: scale, transformHitTests: false, child: child),
      child: widget.child,
    ),
  );
}

/// Static layered light, like the web hero; never intercepts map gestures.
class SkyBackdrop extends StatelessWidget {
  const SkyBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: ExcludeSemantics(
          child: Image.asset(
            'assets/backgrounds/entry/app-soft-blue-portrait.png',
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

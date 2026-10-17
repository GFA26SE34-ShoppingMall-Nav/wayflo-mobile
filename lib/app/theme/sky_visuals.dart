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
    child: AnimatedScale(
      scale:
          widget.enabled && _pressed && !MediaQuery.disableAnimationsOf(context)
          ? WfDashButtons.pressedScale
          : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : WfDashMotion.fast,
      curve: WfDashMotion.easeOut,
      child: widget.child,
    ),
  );
}

/// Static layered light, like the web hero; never intercepts map gestures.
class SkyBackdrop extends StatelessWidget {
  const SkyBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: SkyVisuals.pageGradient),
    child: CustomPaint(painter: const _SkyContours(), child: child),
  );
}

class _SkyContours extends CustomPainter {
  const _SkyContours();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final glow = Rect.fromCircle(
      center: Offset(size.width * .95, size.height * .12),
      radius: size.width * .9,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x99B7DEFF), Color(0x00B7DEFF)],
        ).createShader(glow),
    );
    final stroke = Paint()
      ..color = const Color(0x24FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 1.04, size.height * .12),
          width: size.width * (1.2 + i * .25),
          height: size.width * (1.5 + i * .25),
        ),
        stroke,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SkyContours oldDelegate) => false;
}

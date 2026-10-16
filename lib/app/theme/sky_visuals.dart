import 'package:flutter/material.dart';
import 'wayflo_design_tokens.dart';

/// Mobile translation of FE develop's Sky Glass surfaces and primary-buttons.css.
/// No network effects, backdrop blur or perpetual animations on scrolling lists.
abstract final class SkyVisuals {
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0879FF), Color(0xFF004BFA), Color(0xFF126BFF)],
    stops: [0, .6, 1],
  );
  static const secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF0F8FF), Color(0xFFE2F2FF)],
  );
  static const pageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF4FAFF), Color(0xFFE5F2FF), Color(0xFFF6FAFF)],
    stops: [0, .42, 1],
  );
  static const cardShadow = [
    BoxShadow(color: Color(0x141F4782), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x08101B3B), blurRadius: 3, offset: Offset(0, 1)),
  ];
  static const floatingShadow = [
    BoxShadow(color: Color(0x231F4782), blurRadius: 28, offset: Offset(0, 10)),
  ];

  static BoxDecoration surface({
    double radius = 20,
    Color? color,
    bool floating = false,
    bool featured = false,
  }) => BoxDecoration(
    color: color,
    gradient: featured
        ? primaryGradient
        : color == null
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFFBFDFF)],
          )
        : null,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: WfColors.borderDefault),
    boxShadow: floating ? floatingShadow : cardShadow,
  );

  static ButtonStyle actionStyle({
    bool secondary = false,
    bool danger = false,
    String? fontFamily,
  }) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    ),
    shape: const WidgetStatePropertyAll(StadiumBorder()),
    textStyle: WidgetStatePropertyAll(
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? WfColors.textMuted
          : danger
          ? WfColors.statusDanger
          : secondary
          ? WfColors.textLink
          : Colors.white,
    ),
    backgroundColor: WidgetStatePropertyAll(
      secondary || danger ? Colors.white : WfColors.actionPrimary,
    ),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    elevation: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? 0
          : states.contains(WidgetState.pressed)
          ? 1
          : 3,
    ),
    shadowColor: WidgetStatePropertyAll(
      danger ? const Color(0x30E86278) : const Color(0x380870F5),
    ),
    side: WidgetStateProperty.resolveWith(
      (states) => BorderSide(
        color: states.contains(WidgetState.disabled)
            ? WfColors.borderDefault
            : danger
            ? WfColors.statusDangerBorder
            : secondary
            ? const Color(0xFFD6E8FF)
            : const Color(0xFF63AEFF),
      ),
    ),
    backgroundBuilder: (context, states, child) {
      final disabled = states.contains(WidgetState.disabled);
      return AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : WfMotion.normal,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(WfRadius.pill),
          color: disabled ? WfColors.backgroundDisabled : null,
          gradient: disabled
              ? null
              : danger
              ? const LinearGradient(
                  colors: [Color(0xFFFFFDFD), Color(0xFFFFF0F3)],
                )
              : secondary
              ? secondaryGradient
              : primaryGradient,
        ),
        child: disabled
            ? child
            : DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(WfRadius.pill),
                  gradient: RadialGradient(
                    center: secondary || danger
                        ? Alignment.bottomRight
                        : Alignment.topRight,
                    radius: 1.2,
                    colors: [
                      Colors.white.withValues(
                        alpha: secondary || danger ? .1 : .22,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: child,
              ),
      );
    },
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
          ? .985
          : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : WfMotion.fast,
      curve: Curves.easeOutCubic,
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

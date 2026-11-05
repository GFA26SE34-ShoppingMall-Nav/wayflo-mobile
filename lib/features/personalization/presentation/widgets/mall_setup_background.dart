import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

/// Quiet blue edges keep all six setup screens in the same visual family.
class MallSetupBackground extends StatelessWidget {
  const MallSetupBackground({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(
    key: ValueKey('mall-setup-background'),
    painter: _SetupSkyPainter(),
    child: SizedBox.expand(),
  );
}

class _SetupSkyPainter extends CustomPainter {
  const _SetupSkyPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            WayFloTokens.successFill,
            WayFloTokens.bgTint,
            WayFloTokens.successFill,
          ],
          stops: [0, .48, 1],
        ).createShader(bounds),
    );
    final ribbon = Paint()
      ..color = WayFloTokens.glassHighlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < 3; i++) {
      final inset = i * 18.0;
      canvas.drawPath(
        Path()
          ..moveTo(size.width * .68 + inset, 0)
          ..quadraticBezierTo(
            size.width * .78,
            size.height * .17,
            size.width,
            size.height * .18 + inset,
          ),
        ribbon,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, size.height * .70 + inset)
          ..cubicTo(
            size.width * .36,
            size.height * .74,
            size.width * .46,
            size.height * .97,
            size.width,
            size.height * .99 - inset,
          ),
        ribbon,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SetupSkyPainter oldDelegate) => false;
}

/// Fade to zero opacity on every edge, including the middle of each side.
class MallArtworkFade extends StatelessWidget {
  const MallArtworkFade({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => const LinearGradient(
      colors: [
        WayFloTokens.transparent,
        WayFloTokens.bgPrimary,
        WayFloTokens.bgPrimary,
        WayFloTokens.transparent,
      ],
      stops: [0, .14, .86, 1],
    ).createShader(bounds),
    child: ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          WayFloTokens.transparent,
          WayFloTokens.bgPrimary,
          WayFloTokens.bgPrimary,
          WayFloTokens.transparent,
        ],
        stops: [0, .12, .88, 1],
      ).createShader(bounds),
      child: child,
    ),
  );
}

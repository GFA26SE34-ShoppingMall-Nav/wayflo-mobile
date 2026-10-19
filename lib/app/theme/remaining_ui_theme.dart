import 'package:flutter/material.dart';

/// Opt-in geometry for the approved Visitor / Staff screen refresh.
/// Map canvases and the previously approved entry screens keep their own theme.
@immutable
class RemainingUiGeometry extends ThemeExtension<RemainingUiGeometry> {
  const RemainingUiGeometry();
  @override
  RemainingUiGeometry copyWith() => this;
  @override
  RemainingUiGeometry lerp(covariant RemainingUiGeometry? other, double t) =>
      this;
}

abstract final class RemainingUiTheme {
  static bool active(BuildContext context) =>
      Theme.of(context).extension<RemainingUiGeometry>() != null;

  static ThemeData apply(ThemeData base) {
    const blue = Color(0xff1460ff);
    const ink = Color(0xff14213d);
    const muted = Color(0xff526481);
    const line = Color(0xffe0e7f2);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: line),
    );
    ButtonStyle button(Color foreground, Color background, {Color? outline}) =>
        ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          shape: WidgetStatePropertyAll(shape),
          elevation: const WidgetStatePropertyAll(0),
          backgroundBuilder: (context, states, child) =>
              child ?? const SizedBox.shrink(),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? const Color(0xffe4e9f2)
                : background,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? muted : foreground,
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: outline ?? Colors.transparent),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: 'Geist',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
    return base.copyWith(
      extensions: [
        ...base.extensions.values.where((e) => e is! RemainingUiGeometry),
        const RemainingUiGeometry(),
      ],
      scaffoldBackgroundColor: const Color(0xfff7f8fc),
      textTheme: base.textTheme.copyWith(
        titleLarge: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 22,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        titleMedium: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
        bodyMedium: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 14,
          height: 1.5,
          color: ink,
        ),
        bodySmall: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 12,
          height: 1.45,
          color: muted,
        ),
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: const Color(0xfff7f8fc),
        titleTextStyle: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: button(Colors.white, blue),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: button(Colors.white, blue),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button(blue, Colors.white, outline: line),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: blue, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: shape,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        selectedColor: const Color(0xffeaf1ff),
        backgroundColor: Colors.white,
        labelStyle: const TextStyle(
          fontFamily: 'Geist',
          fontSize: 13,
          color: ink,
        ),
        side: const BorderSide(color: line),
      ),
      cardTheme: base.cardTheme.copyWith(
        shape: shape,
        elevation: 0,
        color: Colors.white,
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
    );
  }
}

/// Static brand curves, painted once rather than a full-resolution photo,
/// blur layer or animation underneath a scrolling list on low-end phones.
class RemainingUiBackdrop extends StatelessWidget {
  const RemainingUiBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Positioned.fill(
        child: ExcludeSemantics(
          child: RepaintBoundary(child: CustomPaint(painter: _BrandCurves())),
        ),
      ),
      child,
    ],
  );
}

class _BrandCurves extends CustomPainter {
  const _BrandCurves();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xfff7f8fc), BlendMode.src);
    final w = size.width, h = size.height;
    final bottom = Path()
      ..moveTo(0, h * .86)
      ..cubicTo(w * .45, h, w * .80, h * .98, w, h * .65)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottom, Paint()..color = const Color(0xffeaf1ff));
    final ribbon = Path()
      ..moveTo(w * .65, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * .23)
      ..quadraticBezierTo(w * .9, h * .06, w * .65, 0);
    canvas.drawPath(ribbon, Paint()..color = const Color(0xffeff5ff));
    canvas.drawPath(
      Path()
        ..moveTo(w * .4, h * .98)
        ..quadraticBezierTo(w * .94, h * 1.05, w, h * .80),
      Paint()
        ..color = const Color(0xffdce7fc)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_BrandCurves oldDelegate) => false;
}

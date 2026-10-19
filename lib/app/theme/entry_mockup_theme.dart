import 'package:flutter/material.dart';
import 'wayflo_dash_tokens.dart';

class MobileMockupGeometry extends ThemeExtension<MobileMockupGeometry> {
  const MobileMockupGeometry();
  @override
  MobileMockupGeometry copyWith() => this;
  @override
  MobileMockupGeometry lerp(covariant MobileMockupGeometry? other, double t) =>
      this;
}

/// Approved mobile entry design; deliberately independent of web dashboard radii.
abstract final class EntryText {
  static const pageTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: WfDashColors.text,
    letterSpacing: -.6,
  );
  static const cardTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 18,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
  );
  static const body = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 1.45,
    color: WfDashColors.text,
  );
  static const caption = TextStyle(
    fontFamily: 'Geist',
    fontSize: 14,
    height: 1.4,
    color: Color(0xFF526481),
  );
  static const button = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );
  static const input = body;
}

abstract final class EntryMockupTheme {
  static const radius = BorderRadius.all(Radius.circular(14));
  static const card = BorderRadius.all(Radius.circular(16));
  static ButtonStyle action({bool outlined = false}) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    ),
    textStyle: const WidgetStatePropertyAll(EntryText.button),
    elevation: const WidgetStatePropertyAll(0),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: radius),
    ),
    backgroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled)
          ? WfDashSemantic.disabledBackground
          : outlined
          ? Colors.white
          : WfDashColors.primary,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled)
          ? WfDashSemantic.disabledText
          : outlined
          ? WfDashColors.text
          : Colors.white,
    ),
    side: WidgetStatePropertyAll(
      BorderSide(
        color: outlined ? const Color(0xFFB6C5DC) : Colors.transparent,
      ),
    ),
    backgroundBuilder: (_, _, child) => child ?? const SizedBox.shrink(),
  );
  static ThemeData apply(ThemeData base) {
    const border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: Color(0xFFAFBFDA)),
    );
    return base.copyWith(
      extensions: [
        ...base.extensions.values.where((e) => e is! MobileMockupGeometry),
        const MobileMockupGeometry(),
      ],
      textTheme: base.textTheme.copyWith(
        titleLarge: EntryText.pageTitle,
        titleMedium: EntryText.cardTitle,
        bodyMedium: EntryText.body,
        bodySmall: EntryText.caption,
        labelLarge: EntryText.button,
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: Colors.white,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: WfDashColors.primary, width: 1.5),
        ),
        errorBorder: border.copyWith(
          borderSide: const BorderSide(color: WfDashSemantic.dangerText),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: const BorderSide(
            color: WfDashSemantic.dangerText,
            width: 1.5,
          ),
        ),
        hintStyle: EntryText.input.copyWith(color: const Color(0xFF7183A0)),
        errorStyle: EntryText.caption.copyWith(
          color: WfDashSemantic.dangerText,
        ),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: action()),
      filledButtonTheme: FilledButtonThemeData(style: action()),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: action(outlined: true),
      ),
    );
  }
}

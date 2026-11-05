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
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.title1Size,
    height: 1.2,
    fontWeight: WayFloTypography.bold,
    color: WfDashColors.text,
    letterSpacing: -.6,
  );
  static const cardTitle = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.cardTitleSize,
    height: 1.35,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
  );
  static const body = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.calloutSize,
    height: 1.45,
    color: WfDashColors.text,
  );
  static const caption = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.compactBodySize,
    height: 1.4,
    color: WayFloTokens.textMuted,
  );
  static const button = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.calloutSize,
    height: 1.25,
    fontWeight: WayFloTypography.semibold,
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
          ? WayFloTokens.bgPrimary
          : WfDashColors.primary,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled)
          ? WfDashSemantic.disabledText
          : outlined
          ? WfDashColors.text
          : WayFloTokens.bgPrimary,
    ),
    side: WidgetStatePropertyAll(
      BorderSide(
        color: outlined ? WayFloTokens.lightAccent : WayFloTokens.transparent,
      ),
    ),
    backgroundBuilder: (_, _, child) => child ?? const SizedBox.shrink(),
  );
  static ThemeData apply(ThemeData base) {
    const border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: WayFloTokens.lightAccent),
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
        fillColor: WayFloTokens.bgPrimary,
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
        hintStyle: EntryText.input.copyWith(color: WayFloTokens.textMuted),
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

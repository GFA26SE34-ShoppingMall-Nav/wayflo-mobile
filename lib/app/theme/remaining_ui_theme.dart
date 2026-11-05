import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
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
    const blue = WayFloTokens.actionBlue;
    const ink = WayFloTokens.ink;
    const muted = WayFloTokens.textMuted;
    const line = WayFloTokens.selectedFill;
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
                ? WayFloTokens.surfaceBorder
                : background,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? muted : foreground,
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: outline ?? WayFloTokens.transparent),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: WayFloTokens.fontFamily,
              fontSize: WayFloTypography.compactBodySize,
              fontWeight: WayFloTypography.semibold,
            ),
          ),
        );
    return base.copyWith(
      extensions: [
        ...base.extensions.values.where((e) => e is! RemainingUiGeometry),
        const RemainingUiGeometry(),
      ],
      scaffoldBackgroundColor: WayFloTokens.bgTint,
      textTheme: base.textTheme.copyWith(
        titleLarge: const TextStyle(
          fontFamily: WayFloTokens.fontFamily,
          fontSize: WayFloTypography.title2Size,
          height: 1.3,
          fontWeight: WayFloTypography.bold,
          color: ink,
        ),
        titleMedium: const TextStyle(
          fontFamily: WayFloTokens.fontFamily,
          fontSize: WayFloTypography.calloutSize,
          height: 1.4,
          fontWeight: WayFloTypography.semibold,
          color: ink,
        ),
        bodyMedium: const TextStyle(
          fontFamily: WayFloTokens.fontFamily,
          fontSize: WayFloTypography.compactBodySize,
          height: 1.5,
          color: ink,
        ),
        bodySmall: const TextStyle(
          fontFamily: WayFloTokens.fontFamily,
          fontSize: WayFloTypography.captionSize,
          height: 1.45,
          color: muted,
        ),
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: WayFloTokens.bgTint,
        titleTextStyle: const TextStyle(
          fontFamily: WayFloTokens.fontFamily,
          fontSize: WayFloTypography.title3Size,
          fontWeight: WayFloTypography.bold,
          color: ink,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: button(WayFloTokens.bgPrimary, blue),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: button(WayFloTokens.bgPrimary, blue),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button(blue, WayFloTokens.bgPrimary, outline: line),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: WayFloTokens.bgPrimary,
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
        selectedColor: WayFloTokens.selectedFill,
        backgroundColor: WayFloTokens.bgPrimary,
        labelStyle: const TextStyle(
          fontFamily: WayFloTokens.fontFamily,
          fontSize: WayFloTypography.footnoteSize,
          color: ink,
        ),
        side: const BorderSide(color: line),
      ),
      cardTheme: base.cardTheme.copyWith(
        shape: shape,
        elevation: 0,
        color: WayFloTokens.bgPrimary,
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: WayFloTokens.bgPrimary,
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

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Map-only mobile tokens. Dashboard/auth retain their existing system.
abstract final class MapGeometry {
  static const control = BorderRadius.all(Radius.circular(14));
  static const card = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(24));
  static const shadow = [
    BoxShadow(
      color: WayFloTokens.shadowSubtle,
      blurRadius: 12,
      offset: Offset(0, 3),
    ),
  ];
  static BoxDecoration surface({double radius = 16, bool floating = false}) =>
      BoxDecoration(
        color: WayFloTokens.bgPrimary,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: WayFloTokens.surfaceBorder),
        boxShadow: floating ? shadow : null,
      );
}

class MapText extends TextStyle {
  const MapText.caption({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.compactBodySize,
        height: 1.4,
        fontWeight: WayFloTypography.regular,
      );
  const MapText.body({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.calloutSize,
        height: 1.4,
        fontWeight: WayFloTypography.regular,
      );
  const MapText.input({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.calloutSize,
        height: 1.4,
        fontWeight: WayFloTypography.regular,
      );
  const MapText.button({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.calloutSize,
        height: 1.25,
        fontWeight: WayFloTypography.semibold,
      );
  const MapText.cardTitle({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.cardTitleSize,
        height: 1.3,
        fontWeight: WayFloTypography.semibold,
      );
  const MapText.pageTitle({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.sectionTitleSize,
        height: 1.25,
        fontWeight: WayFloTypography.bold,
        letterSpacing: -.4,
      );
}

/// Exact label roles retained from the approved map/search layouts.
/// Centralizing these does not change their rendered size, weight or color.
class MapLabelStyle extends TextStyle {
  const MapLabelStyle.buildingTitle()
    : super(
        fontSize: WayFloTypography.title2Size,
        fontWeight: WayFloTypography.bold,
        color: WfDashColors.text,
      );
  const MapLabelStyle.searchHint()
    : super(
        fontSize: WayFloTypography.compactBodySize,
        height: 1.5,
        color: WfDashColors.textSecondary,
      );
  const MapLabelStyle.sectionLabel()
    : super(
        fontSize: WayFloTypography.calloutSize,
        fontWeight: WayFloTypography.semibold,
        color: WfDashColors.text,
      );
  const MapLabelStyle.resultCaption()
    : super(
        fontSize: WayFloTypography.compactBodySize,
        fontWeight: WayFloTypography.regular,
        color: WfDashColors.textSecondary,
      );
  const MapLabelStyle.resultSection()
    : super(
        fontSize: WayFloTypography.calloutSize,
        height: 1.4,
        fontWeight: WayFloTypography.semibold,
        color: WfDashColors.text,
      );
  const MapLabelStyle.historyItem()
    : super(
        fontSize: WayFloTypography.calloutSize,
        height: 1.4,
        fontWeight: WayFloTypography.regular,
        color: WfDashColors.text,
      );
}

/// Opaque surfaces and no backdrop filters keep map controls cheap to render.
class MapExperienceTheme extends StatelessWidget {
  const MapExperienceTheme({super.key, required this.child});
  final Widget child;

  static ButtonStyle action({bool primary = true}) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: MapGeometry.control),
    ),
    textStyle: const WidgetStatePropertyAll(MapText.button()),
    elevation: const WidgetStatePropertyAll(0),
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? WayFloTokens.loadingFill
          : primary
          ? WfDashColors.primary
          : WayFloTokens.bgPrimary,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? WayFloTokens.textMuted
          : primary
          ? WayFloTokens.bgPrimary
          : WfDashColors.primary,
    ),
    side: WidgetStatePropertyAll(
      BorderSide(
        color: primary ? WayFloTokens.transparent : WayFloTokens.surfaceBorder,
      ),
    ),
    backgroundBuilder: (_, _, child) => child ?? const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) {
    final base = DashVisitorTheme.themeData(Theme.of(context));
    const border = OutlineInputBorder(
      borderRadius: MapGeometry.control,
      borderSide: BorderSide(color: WayFloTokens.surfaceBorder),
    );
    return DashVisitorScope(
      child: Theme(
        data: base.copyWith(
          scaffoldBackgroundColor: WayFloTokens.bgPrimary,
          textTheme: base.textTheme.copyWith(
            bodyMedium: const MapText.body(color: WfDashColors.text),
            titleMedium: const MapText.cardTitle(color: WfDashColors.text),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(style: action()),
          filledButtonTheme: FilledButtonThemeData(style: action()),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: action(primary: false),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: WfDashColors.primary,
              textStyle: const MapText.button(),
              shape: const RoundedRectangleBorder(
                borderRadius: MapGeometry.control,
              ),
            ),
          ),
          iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              shape: const RoundedRectangleBorder(
                borderRadius: MapGeometry.control,
              ),
            ),
          ),
          inputDecorationTheme: base.inputDecorationTheme.copyWith(
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: const BorderSide(
                color: WfDashColors.primary,
                width: 2,
              ),
            ),
            fillColor: WayFloTokens.bgPrimary,
            hintStyle: const MapText.input(color: WayFloTokens.textMuted),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: WayFloTokens.bgPrimary,
            surfaceTintColor: WayFloTokens.transparent,
            shape: RoundedRectangleBorder(borderRadius: MapGeometry.sheet),
          ),
        ),
        child: child,
      ),
    );
  }
}

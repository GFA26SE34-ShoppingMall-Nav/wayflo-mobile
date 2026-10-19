import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Map-only mobile tokens. Dashboard/auth retain their existing system.
abstract final class MapGeometry {
  static const control = BorderRadius.all(Radius.circular(14));
  static const card = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(24));
  static const shadow = [
    BoxShadow(color: Color(0x1214213D), blurRadius: 12, offset: Offset(0, 3)),
  ];
  static BoxDecoration surface({double radius = 16, bool floating = false}) =>
      BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFE3EAF3)),
        boxShadow: floating ? shadow : null,
      );
}

class MapText extends TextStyle {
  const MapText.caption({super.color})
    : super(
        fontFamily: 'Geist',
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w400,
      );
  const MapText.body({super.color})
    : super(
        fontFamily: 'Geist',
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w400,
      );
  const MapText.input({super.color})
    : super(
        fontFamily: 'Geist',
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w400,
      );
  const MapText.button({super.color})
    : super(
        fontFamily: 'Geist',
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w600,
      );
  const MapText.cardTitle({super.color})
    : super(
        fontFamily: 'Geist',
        fontSize: 18,
        height: 1.3,
        fontWeight: FontWeight.w600,
      );
  const MapText.pageTitle({super.color})
    : super(
        fontFamily: 'Geist',
        fontSize: 24,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -.4,
      );
}

/// Exact label roles retained from the approved map/search layouts.
/// Centralizing these does not change their rendered size, weight or color.
class MapLabelStyle extends TextStyle {
  const MapLabelStyle.buildingTitle()
    : super(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: WfDashColors.text,
      );
  const MapLabelStyle.searchHint()
    : super(fontSize: 14, height: 1.5, color: WfDashColors.textSecondary);
  const MapLabelStyle.sectionLabel()
    : super(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: WfDashColors.text,
      );
  const MapLabelStyle.resultCaption()
    : super(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: WfDashColors.textSecondary,
      );
  const MapLabelStyle.resultSection()
    : super(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: WfDashColors.text,
      );
  const MapLabelStyle.historyItem()
    : super(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w400,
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
          ? const Color(0xFFE2E8F0)
          : primary
          ? WfDashColors.primary
          : Colors.white,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? const Color(0xFF526481)
          : primary
          ? Colors.white
          : WfDashColors.primary,
    ),
    side: WidgetStatePropertyAll(
      BorderSide(color: primary ? Colors.transparent : const Color(0xFFD6E4F5)),
    ),
    backgroundBuilder: (_, _, child) => child ?? const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) {
    final base = DashVisitorTheme.themeData(Theme.of(context));
    const border = OutlineInputBorder(
      borderRadius: MapGeometry.control,
      borderSide: BorderSide(color: Color(0xFFD6E4F5)),
    );
    return DashVisitorScope(
      child: Theme(
        data: base.copyWith(
          scaffoldBackgroundColor: const Color(0xFFF3F5F7),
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
            fillColor: Colors.white,
            hintStyle: const MapText.input(color: Color(0xFF526481)),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: MapGeometry.sheet),
          ),
        ),
        child: child,
      ),
    );
  }
}

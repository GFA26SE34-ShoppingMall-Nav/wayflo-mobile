import 'package:flutter/material.dart';
import 'continuous_page_background.dart';
import 'package:wayflo_mobile/app/theme/remaining_ui_theme.dart';
export 'package:wayflo_mobile/app/theme/remaining_ui_theme.dart';
import 'package:wayflo_mobile/app/theme/entry_mockup_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
export 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

double dashVisitorNavigationHeight(BuildContext context) =>
    (44 + 18 * MediaQuery.textScalerOf(context).scale(1)).clamp(
      WfDashSize.bottomNavigation,
      double.infinity,
    );

/// Shared opt-in dashboard boundary for Visitor, Staff and setup screens.
class DashVisitorScope extends InheritedWidget {
  const DashVisitorScope({super.key, required super.child, this.background});
  final String? background;
  static DashVisitorScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DashVisitorScope>();
  static bool active(BuildContext context) => of(context) != null;
  static double radius(BuildContext context, double legacy) =>
      Theme.of(context).extension<MobileMockupGeometry>() != null ||
          RemainingUiTheme.active(context)
      ? 16
      : WfDashRadius.base;
  @override
  bool updateShouldNotify(DashVisitorScope oldWidget) =>
      background != oldWidget.background;
}

abstract final class DashVisitorVisuals {
  static const primaryGradient = WfDashButtons.primary;
  static const cardShadow = WfDashShadows.card;
  static const floatingShadow = WfDashShadows.card;
  static BoxDecoration surface({
    double radius = 8,
    Color? color,
    bool floating = false,
    bool featured = false,
  }) => BoxDecoration(
    color: featured ? null : color ?? WfDashColors.cardBackground,
    gradient: featured ? primaryGradient : null,
    borderRadius: WfDashRadius.all,
    border: Border.all(color: WfDashColors.cardBorder),
    boxShadow: WfDashShadows.card,
  );
  static ButtonStyle actionStyle({
    bool secondary = false,
    bool danger = false,
    String? fontFamily,
  }) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(
        horizontal: WfDashButtons.horizontalPadding,
        vertical: WfDashButtons.verticalPadding,
      ),
    ),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: WfDashRadius.all),
    ),
    textStyle: WidgetStatePropertyAll(
      WfDashType.button.copyWith(fontFamily: 'Geist'),
    ),
    elevation: const WidgetStatePropertyAll(0),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? WfDashButtons.disabledText
          : danger
          ? WfDashButtons.dangerText
          : secondary
          ? WfDashButtons.secondaryText
          : Colors.white,
    ),
    side: WidgetStateProperty.resolveWith(
      (states) => BorderSide(
        color: states.contains(WidgetState.disabled)
            ? WfDashColors.cardBorder
            : danger
            ? WfDashButtons.dangerBorder
            : secondary
            ? WfDashButtons.secondaryBorder
            : WfDashButtons.primaryBorder,
      ),
    ),
    backgroundBuilder: (context, states, child) => DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: WfDashRadius.all,
        color: states.contains(WidgetState.disabled)
            ? WfDashButtons.disabledBackground
            : danger
            ? WfDashColors.dangerBackground
            : null,
        gradient: states.contains(WidgetState.disabled) || danger
            ? null
            : secondary
            ? WfDashButtons.secondary
            : WfDashButtons.primary,
      ),
      child: child,
    ),
  );
}

BoxDecoration dashScopedSurface(
  BuildContext context, {
  double radius = 20,
  Color? color,
  bool floating = false,
  bool featured = false,
}) =>
    Theme.of(context).extension<MobileMockupGeometry>() != null ||
        RemainingUiTheme.active(context)
    ? BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WfDashColors.cardBorder),
        boxShadow: WfDashShadows.card,
      )
    : DashVisitorVisuals.surface(
        color: color,
        floating: floating,
        featured: featured,
      );

class DashVisitorTheme extends StatelessWidget {
  const DashVisitorTheme({
    super.key,
    required this.child,
    this.background,
    this.modern = false,
  });
  final Widget child;
  final String? background;
  final bool modern;

  /// Used by the root app theme as well as page scopes, so Navigator overlays
  /// opened from a State context cannot fall back to legacy geometry.
  static ThemeData themeData(ThemeData base, {bool modern = false}) {
    const shape = RoundedRectangleBorder(borderRadius: WfDashRadius.all);
    const inputBorder = OutlineInputBorder(
      borderRadius: WfDashRadius.all,
      borderSide: BorderSide(color: WfDashInput.border),
    );
    final text = base.textTheme
        .apply(
          fontFamily: 'Geist',
          bodyColor: WfDashColors.text,
          displayColor: WfDashColors.text,
        )
        .copyWith(
          displayLarge: WfDashType.metric.copyWith(fontFamily: 'Geist'),
          displayMedium: WfDashType.metricSmall.copyWith(fontFamily: 'Geist'),
          displaySmall: WfDashType.pageTitle.copyWith(fontFamily: 'Geist'),
          headlineLarge: WfDashType.pageTitle.copyWith(fontFamily: 'Geist'),
          headlineMedium: WfDashType.pageTitle.copyWith(fontFamily: 'Geist'),
          headlineSmall: WfDashType.pageTitle.copyWith(fontFamily: 'Geist'),
          titleLarge: WfDashType.pageTitle.copyWith(fontFamily: 'Geist'),
          titleMedium: WfDashType.cardTitle.copyWith(fontFamily: 'Geist'),
          titleSmall: WfDashType.cardTitle.copyWith(fontFamily: 'Geist'),
          bodyLarge: WfDashType.input.copyWith(fontFamily: 'Geist'),
          bodyMedium: WfDashType.body.copyWith(fontFamily: 'Geist'),
          bodySmall: WfDashType.caption.copyWith(fontFamily: 'Geist'),
          labelLarge: WfDashType.button.copyWith(fontFamily: 'Geist'),
          labelMedium: WfDashTypography.navigationLabel,
          labelSmall: WfDashType.caption.copyWith(fontFamily: 'Geist'),
        );

    final themed = base.copyWith(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      textTheme: text,
      cardTheme: const CardThemeData(
        shape: shape,
        color: Colors.white,
        elevation: 2,
        shadowColor: Color(0x16214E8A),
        margin: EdgeInsets.zero,
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: WfDashType.caption.copyWith(
          fontFamily: 'Geist',
          color: Colors.white,
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: shape,
        minTileHeight: 48,
        minVerticalPadding: 8,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        titleTextStyle: WfDashType.cardTitle.copyWith(fontFamily: 'Geist'),
        subtitleTextStyle: WfDashType.caption.copyWith(fontFamily: 'Geist'),
        iconColor: WfDashColors.primary,
      ),
      menuTheme: const MenuThemeData(
        style: MenuStyle(shape: WidgetStatePropertyAll(shape)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: WfDashType.input.copyWith(fontFamily: 'Geist'),
        menuStyle: const MenuStyle(shape: WidgetStatePropertyAll(shape)),
      ),
      timePickerTheme: const TimePickerThemeData(
        shape: shape,
        hourMinuteShape: shape,
        dayPeriodShape: shape,
      ),
      checkboxTheme: const CheckboxThemeData(
        shape: shape,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: WfDashColors.text,
        shape: shape,
        contentTextStyle: WfDashType.body.copyWith(
          fontFamily: 'Geist',
          color: Colors.white,
        ),
        insetPadding: const EdgeInsets.all(16),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: WfDashColors.primary,
      ),
      scaffoldBackgroundColor: WfDashColors.background,
      colorScheme: base.colorScheme.copyWith(
        primary: WfDashColors.primary,
        secondary: WfDashColors.primary,
        onSecondary: Colors.white,
        secondaryContainer: WfDashColors.selectedBackground,
        onSecondaryContainer: WfDashColors.text,
        tertiary: WfDashColors.primary,
        onTertiary: Colors.white,
        onSurfaceVariant: WfDashColors.textSecondary,
        outline: WfDashInput.border,
        outlineVariant: WfDashColors.cardBorder,
        surfaceContainerLow: WfDashColors.tint50,
        surfaceContainer: WfDashColors.background,
        surfaceContainerHigh: WfDashColors.tint100,
        surfaceContainerHighest: WfDashColors.tint200,
        errorContainer: WfDashColors.dangerBackground,
        onErrorContainer: WfDashSemantic.dangerText,
        onPrimary: Colors.white,
        primaryContainer: WfDashColors.selectedBackground,
        onPrimaryContainer: WfDashColors.text,
        surface: Colors.white,
        onSurface: WfDashColors.text,
        error: WfDashColors.danger,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: WfDashColors.glassTint,
        surfaceTintColor: Colors.transparent,
        foregroundColor: WfDashColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: WfDashType.cardTitle.copyWith(fontFamily: 'Geist'),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: DashVisitorVisuals.actionStyle(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: DashVisitorVisuals.actionStyle(),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: DashVisitorVisuals.actionStyle(secondary: true),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: shape,
          minimumSize: const Size(44, 44),
          textStyle: WfDashType.button.copyWith(fontFamily: 'Geist'),
          foregroundColor: WfDashColors.primary,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: shape,
          minimumSize: const Size(44, 44),
          foregroundColor: WfDashColors.primary,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          shape: const WidgetStatePropertyAll(shape),
          textStyle: WidgetStatePropertyAll(
            WfDashType.button.copyWith(fontFamily: 'Geist'),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: WfDashColors.cardBorder),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? WfDashColors.selectedBackground
                : Colors.white,
          ),
          foregroundColor: const WidgetStatePropertyAll(WfDashColors.text),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        shape: shape,
        color: Colors.white,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: shape,
        backgroundColor: Colors.white,
        selectedColor: WfDashColors.selectedBackground,
        side: const BorderSide(color: WfDashColors.cardBorder),
        labelStyle: WfDashType.body.copyWith(fontFamily: 'Geist'),
        secondaryLabelStyle: WfDashType.body.copyWith(fontFamily: 'Geist'),
        padding: const EdgeInsets.all(8),
      ),
      datePickerTheme: const DatePickerThemeData(
        shape: shape,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        headerForegroundColor: WfDashColors.text,
        headerBackgroundColor: WfDashColors.tint100,
      ),
      dialogTheme: DialogThemeData(
        shape: shape,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: WfDashType.cardTitle.copyWith(fontFamily: 'Geist'),
        contentTextStyle: WfDashType.body.copyWith(fontFamily: 'Geist'),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: shape,
        dragHandleColor: WfDashColors.cardBorder,
        dragHandleSize: Size(36, 4),
        backgroundColor: WfDashColors.glass,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: WfDashColors.cardBorder,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: WfDashInput.horizontalPadding,
          vertical: WfDashInput.verticalPadding,
        ),
        hintStyle: WfDashType.input.copyWith(
          fontFamily: 'Geist',
          color: WfDashInput.placeholder,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: WfDashColors.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: WfDashInput.errorBorder),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(
            color: WfDashInput.errorBorder,
            width: 2,
          ),
        ),
        errorStyle: WfDashTypography.error,
        errorMaxLines: 4,
      ),
    );
    return modern || base.extension<RemainingUiGeometry>() != null
        ? RemainingUiTheme.apply(themed)
        : themed;
  }

  @override
  Widget build(BuildContext context) => DashVisitorScope(
    background: background,
    child: Theme(
      data: themeData(Theme.of(context), modern: modern),
      child: child,
    ),
  );
}

class DashVisitorBackdrop extends StatelessWidget {
  const DashVisitorBackdrop({super.key, required this.child, this.background});
  final Widget child;
  final String? background;
  @override
  Widget build(BuildContext context) {
    final requestedAsset =
        background ?? DashVisitorScope.of(context)?.background;
    if (requestedAsset == null) {
      return child; // Never replace map/viewer canvases with artwork.
    }
    if (ContinuousPageBackground.active(context)) return child;
    const asset = 'app-soft-blue-portrait.png';
    if (RemainingUiTheme.active(context)) {
      return RemainingUiBackdrop(child: child);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: Image.asset(
              'assets/backgrounds/entry/$asset',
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
}

/// Uses a requested artwork even inside the modern Remaining UI theme.
/// Intended for non-map pages that explicitly share an entry background.
class DashAssetBackdrop extends StatelessWidget {
  const DashAssetBackdrop({
    super.key,
    required this.background,
    required this.child,
  });

  final String background;
  final Widget child;

  @override
  Widget build(BuildContext context) => ContinuousPageBackground.active(context)
      ? child
      : Stack(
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

/// Scaffold adapter keeps all existing controllers/actions with their callers.
class DashVisitorScaffold extends StatelessWidget {
  const DashVisitorScaffold({
    super.key,
    this.background = 'app-soft-blue-portrait.png',
    this.appBar,
    this.body,
    this.backgroundColor,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.modern = false,
  });
  /// Non-map screens share full-viewport artwork by default. Explicit null is
  /// reserved for opaque viewer/map surfaces that must retain their own canvas.
  final String? background;
  final PreferredSizeWidget? appBar;
  final Widget? body, bottomNavigationBar, floatingActionButton;
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;
  final bool extendBody, extendBodyBehindAppBar;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool modern;
  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    modern: modern,
    background: background,
    child: _buildScaffold(),
  );

  Widget _buildScaffold() {
    final scaffold = Scaffold(
      backgroundColor: background == null
          ? backgroundColor ?? WfDashColors.background
          : Colors.transparent,
      appBar: appBar,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      extendBody: extendBody,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      body: body == null
          ? null
          : DashVisitorBackdrop(background: background, child: body!),
    );
    return background == null
        ? scaffold
        : ContinuousPageBackground(child: scaffold);
  }
}

class DashVisitorPage extends StatelessWidget {
  const DashVisitorPage({
    super.key,
    required this.title,
    required this.child,
    required this.background,
    this.subtitle,
    this.action,
    this.bottom,
    this.largeHeader = false,
    this.modern = false,
  });
  final String title, background;
  final String? subtitle;
  final Widget child;
  final Widget? action, bottom;
  final bool largeHeader;
  final bool modern;
  @override
  Widget build(BuildContext context) => DashVisitorScaffold(
    modern: modern,
    background: background,
    appBar: largeHeader
        ? null
        : AppBar(
            title: Text(title, style: WfDashType.cardTitle),
            actions: [?action],
          ),
    bottomNavigationBar: bottom,
    body: SafeArea(
      top: largeHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (largeHeader)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: WfDashType.pageTitle),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: WfDashType.body.copyWith(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class DashVisitorCard extends StatelessWidget {
  const DashVisitorCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: dashScopedSurface(context, color: color),
    child: child,
  );
}

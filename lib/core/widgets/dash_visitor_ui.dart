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
      ? WayFloTokens.radiusCardValue
      : WayFloTokens.radiusCardValue;
  @override
  bool updateShouldNotify(DashVisitorScope oldWidget) =>
      background != oldWidget.background;
}

abstract final class DashVisitorVisuals {
  static const primaryGradient = LinearGradient(
    colors: [WayFloTokens.actionBlue, WayFloTokens.actionBlue],
  );
  static const cardShadow = WayFloTokens.shadowSoft;
  static const floatingShadow = WayFloTokens.shadowSoft;
  static BoxDecoration surface({
    double radius = WayFloTokens.radiusCardValue,
    Color? color,
    bool floating = false,
    bool featured = false,
  }) => BoxDecoration(
    color: featured ? null : color ?? WayFloTokens.bgElevated,
    gradient: featured ? primaryGradient : null,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: WayFloTokens.borderSubtle),
    boxShadow: floating ? WayFloTokens.shadowSoft : const [],
  );
  static ButtonStyle actionStyle({
    bool secondary = false,
    bool danger = false,
    String? fontFamily,
  }) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(
      Size(WayFloTokens.minimumTouchTarget, WayFloTokens.controlHeight),
    ),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(
        horizontal: WfDashButtons.horizontalPadding,
        vertical: WfDashButtons.verticalPadding,
      ),
    ),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: WayFloTokens.radiusButton),
    ),
    textStyle: WidgetStatePropertyAll(WayFloTypography.headline),
    elevation: const WidgetStatePropertyAll(0),
    surfaceTintColor: const WidgetStatePropertyAll(WayFloTokens.transparent),
    backgroundColor: const WidgetStatePropertyAll(WayFloTokens.transparent),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? WayFloTokens.disabledLabel
          : danger
          ? WfDashButtons.dangerText
          : secondary
          ? WfDashButtons.secondaryText
          : WayFloTokens.bgPrimary,
    ),
    side: WidgetStateProperty.resolveWith(
      (states) => BorderSide(
        color: states.contains(WidgetState.disabled)
            ? WayFloTokens.borderSubtle
            : danger
            ? WfDashButtons.dangerBorder
            : secondary
            ? WfDashButtons.secondaryBorder
            : WayFloTokens.transparent,
      ),
    ),
    backgroundBuilder: (context, states, child) => DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: WayFloTokens.radiusButton,
        color: states.contains(WidgetState.disabled)
            ? WayFloTokens.disabled
            : danger
            ? WfDashColors.dangerBackground
            : null,
        gradient: states.contains(WidgetState.disabled) || danger
            ? null
            : secondary
            ? const LinearGradient(
                colors: [WayFloTokens.bgPrimary, WayFloTokens.bgPrimary],
              )
            : primaryGradient,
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
        color: color ?? WayFloTokens.bgElevated,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: WayFloTokens.borderSubtle),
        boxShadow: floating ? WayFloTokens.shadowSoft : const [],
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
    final dark = base.brightness == Brightness.dark;
    final background = dark
        ? WayFloTokens.darkBgSecondary
        : WayFloTokens.bgSecondary;
    final surface = dark ? WayFloTokens.darkBgPrimary : WayFloTokens.bgPrimary;
    final elevatedSurface = dark
        ? WayFloTokens.darkBgElevated
        : WayFloTokens.bgElevated;
    final tintedSurface = dark ? WayFloTokens.darkBgTint : WayFloTokens.bgTint;
    final label = dark
        ? WayFloTokens.darkTextPrimary
        : WayFloTokens.textPrimary;
    final secondaryLabel = dark
        ? WayFloTokens.darkTextSecondary
        : WayFloTokens.textSecondary;
    final tertiaryLabel = dark
        ? WayFloTokens.darkTextTertiary
        : WayFloTokens.textTertiary;
    final separator = dark
        ? WayFloTokens.darkSeparator
        : WayFloTokens.separator;
    final opaqueSeparator = dark
        ? WayFloTokens.darkSeparatorOpaque
        : WayFloTokens.separatorOpaque;
    final subtleBorder = dark
        ? WayFloTokens.darkBorderSubtle
        : WayFloTokens.borderSubtle;
    const shape = RoundedRectangleBorder(borderRadius: WayFloTokens.radiusCard);
    const controlShape = RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusControl,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: WayFloTokens.radiusControl,
      borderSide: BorderSide(color: opaqueSeparator),
    );
    final text = base.textTheme
        .apply(
          fontFamily: WayFloTokens.fontFamily,
          bodyColor: label,
          displayColor: label,
        )
        .copyWith(
          displayLarge: WayFloTypography.largeTitle.copyWith(color: label),
          displayMedium: WayFloTypography.title1.copyWith(color: label),
          displaySmall: WayFloTypography.title2.copyWith(color: label),
          headlineLarge: WayFloTypography.title1.copyWith(color: label),
          headlineMedium: WayFloTypography.title2.copyWith(color: label),
          headlineSmall: WayFloTypography.title3.copyWith(color: label),
          titleLarge: WayFloTypography.title2.copyWith(color: label),
          titleMedium: WayFloTypography.headline.copyWith(color: label),
          titleSmall: WayFloTypography.subheadline.copyWith(
            color: secondaryLabel,
          ),
          bodyLarge: WayFloTypography.body.copyWith(color: label),
          bodyMedium: WayFloTypography.callout.copyWith(color: label),
          bodySmall: WayFloTypography.footnote.copyWith(color: secondaryLabel),
          labelLarge: WayFloTypography.headline.copyWith(color: label),
          labelMedium: WayFloTypography.footnote.copyWith(
            color: secondaryLabel,
          ),
          labelSmall: WayFloTypography.caption.copyWith(color: secondaryLabel),
        );

    final themed = base.copyWith(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      textTheme: text,
      cardTheme: CardThemeData(
        shape: shape,
        color: elevatedSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: WfDashType.caption.copyWith(
          fontFamily: WayFloTokens.fontFamily,
          color: WayFloTokens.bgPrimary,
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: shape,
        minTileHeight: 48,
        minVerticalPadding: 8,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        titleTextStyle: WayFloTypography.headline.copyWith(color: label),
        subtitleTextStyle: WayFloTypography.footnote.copyWith(
          color: secondaryLabel,
        ),
        iconColor: WayFloTokens.brandBlue,
      ),
      menuTheme: const MenuThemeData(
        style: MenuStyle(shape: WidgetStatePropertyAll(shape)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: WfDashType.input.copyWith(
          fontFamily: WayFloTokens.fontFamily,
        ),
        menuStyle: const MenuStyle(shape: WidgetStatePropertyAll(shape)),
      ),
      timePickerTheme: const TimePickerThemeData(
        shape: shape,
        hourMinuteShape: shape,
        dayPeriodShape: shape,
      ),
      checkboxTheme: const CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      radioTheme: const RadioThemeData(
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? WayFloTokens.bgPrimary
              : tertiaryLabel,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? WayFloTokens.success
              : opaqueSeparator,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? WayFloTokens.darkBgElevated : label,
        shape: shape,
        contentTextStyle: WfDashType.body.copyWith(
          fontFamily: WayFloTokens.fontFamily,
          color: WayFloTokens.bgPrimary,
        ),
        insetPadding: const EdgeInsets.all(16),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: WayFloTokens.brandBlue,
      ),
      scaffoldBackgroundColor: background,
      colorScheme: base.colorScheme.copyWith(
        primary: WayFloTokens.actionBlue,
        secondary: WayFloTokens.actionBlue,
        onSecondary: WayFloTokens.bgPrimary,
        secondaryContainer: tintedSurface,
        onSecondaryContainer: label,
        tertiary: WayFloTokens.brandBlue,
        onTertiary: WayFloTokens.bgPrimary,
        onSurfaceVariant: secondaryLabel,
        outline: opaqueSeparator,
        outlineVariant: subtleBorder,
        surfaceContainerLow: surface,
        surfaceContainer: background,
        surfaceContainerHigh: tintedSurface,
        surfaceContainerHighest: elevatedSurface,
        errorContainer: WfDashColors.dangerBackground,
        onErrorContainer: WfDashSemantic.dangerText,
        onPrimary: WayFloTokens.bgPrimary,
        primaryContainer: WayFloTokens.accentOverlay,
        onPrimaryContainer: label,
        surface: surface,
        onSurface: label,
        error: WayFloTokens.destructive,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: WayFloTokens.transparent,
        foregroundColor: label,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: WayFloTypography.headline.copyWith(color: label),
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
          shape: controlShape,
          minimumSize: const Size(44, 44),
          textStyle: WfDashType.button.copyWith(
            fontFamily: WayFloTokens.fontFamily,
          ),
          foregroundColor: WayFloTokens.brandBlue,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: controlShape,
          minimumSize: const Size(44, 44),
          foregroundColor: WayFloTokens.brandBlue,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          shape: const WidgetStatePropertyAll(shape),
          textStyle: WidgetStatePropertyAll(
            WfDashType.button.copyWith(fontFamily: WayFloTokens.fontFamily),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: subtleBorder)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? tintedSurface : surface,
          ),
          foregroundColor: WidgetStatePropertyAll(label),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(shape: shape, color: elevatedSurface),
      chipTheme: base.chipTheme.copyWith(
        shape: shape,
        backgroundColor: surface,
        selectedColor: tintedSurface,
        side: BorderSide(color: subtleBorder),
        labelStyle: WayFloTypography.subheadline.copyWith(color: label),
        secondaryLabelStyle: WayFloTypography.subheadline.copyWith(
          color: label,
        ),
        padding: const EdgeInsets.all(8),
      ),
      datePickerTheme: DatePickerThemeData(
        shape: shape,
        backgroundColor: elevatedSurface,
        surfaceTintColor: WayFloTokens.transparent,
        headerForegroundColor: label,
        headerBackgroundColor: tintedSurface,
      ),
      dialogTheme: DialogThemeData(
        shape: shape,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: elevatedSurface,
        surfaceTintColor: WayFloTokens.transparent,
        titleTextStyle: WayFloTypography.headline.copyWith(color: label),
        contentTextStyle: WayFloTypography.body.copyWith(color: label),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: WayFloTokens.radiusSheet,
        ),
        dragHandleColor: opaqueSeparator,
        dragHandleSize: const Size(36, 4),
        backgroundColor: elevatedSurface,
        surfaceTintColor: WayFloTokens.transparent,
      ),
      dividerTheme: DividerThemeData(color: separator, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: WfDashInput.horizontalPadding,
          vertical: WfDashInput.verticalPadding,
        ),
        hintStyle: WfDashType.input.copyWith(
          fontFamily: WayFloTokens.fontFamily,
          color: tertiaryLabel,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: WayFloTokens.brandBlue, width: 2),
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
          : WayFloTokens.transparent,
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
    this.color = WayFloTokens.bgPrimary,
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

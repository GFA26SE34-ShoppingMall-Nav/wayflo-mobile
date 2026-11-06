// Token "dashboard" của WayFlo cho mobile, tương ứng khối --wf-dash-* trong wayflo-frontend/src/styles/wayflo-theme.css.
// Giá trị đã chỉnh cho điện thoại: vùng chạm >= 44, card padding 16 (web 24), không có sidebar (dùng bottom navigation),
// chữ nội dung 14/22 nhưng ô nhập 16 để iOS không tự phóng to. Dimension là logical pixel.
// Quy tắc bo góc giống web: mọi khối (nút, tag, chip, card, ô nhập) bo 8, không dùng viên thuốc;
// chỉ chấm trạng thái, avatar, spinner, công tắc và thanh tiến độ tròn hẳn.
import 'package:flutter/material.dart';

/// Design tokens tối giản theo Apple HIG dành cho các màn hình WayFlo mới.
///
/// Lớp này được bổ sung song song với hệ `WfDash*` hiện tại để các màn hình
/// đang chạy không bị thay đổi giao diện ngoài ý muốn. Khi xây dựng hoặc làm
/// mới một widget, ưu tiên dùng các token này thay vì hard-code màu, bán kính
/// và bóng đổ trong widget.
abstract final class WayFloTokens {
  // Null lets Flutter use the platform system font (SF Pro on iOS).
  static const String? fontFamily = null;

  // Semantic colors. Widgets should consume these names instead of raw colors.
  static const Color bgPrimary = Color(0xFFFFFFFF);
  static const Color bgSecondary = Color(0xFFFFFFFF);
  static const Color bgElevated = Color(0xFFFFFFFF);
  static const Color bgTint = Color(0xFFF2F4F7);
  static const Color brandBlue = Color(0xFF0066F5);
  static const Color actionBlue = brandBlue;
  static const Color textPrimary = Color(0xFF101C33);
  static const Color textSecondary = Color(0xFF526078);
  static const Color textTertiary = Color(0x4D3C3C43);
  static const Color placeholder = Color(0x4D3C3C43);
  static const Color separator = Color(0x493C3C43);
  static const Color separatorOpaque = Color(0xFFE1E6EF);
  static const Color borderSubtle = Color(0xFFE1E6EF);
  static const Color destructive = Color(0xFFB42332);
  static const Color success = Color(0xFF187548);
  static const Color warning = Color(0xFF8A5600);
  static const Color disabled = Color(0xFFE5E5EA);
  static const Color disabledLabel = Color(0xFF8E8E93);

  // Shared colors for text contrast, feedback and overlays.
  static const Color textMuted = textSecondary;
  static const Color textInverse = Color(0xFFFFFFFF);
  static const Color ink = textPrimary;
  static const Color controlBorder = Color(0xFF7C91B0);
  static const Color surfaceBorder = separatorOpaque;
  static const Color selectedFill = Color(0xFFDCEEFF);
  static const Color actionPressed = Color(0xFF0049EE);
  static const Color info = Color(0xFF1D4ED8);
  static const Color successText = success;
  static const Color successFill = Color(0xFFEAFBF1);
  static const Color successBorder = Color(0xFFBBF7D0);
  static const Color warningText = warning;
  static const Color warningFill = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color dangerText = destructive;
  static const Color dangerFill = Color(0xFFFFF1F3);
  static const Color dangerBorder = Color(0xFFFECACA);
  static const Color cyan = Color(0xFF0369A1);
  static const Color lightAccent = Color(0xFF93C5FD);
  static const Color loadingFill = Color(0xFFE2E8F0);
  static const Color googleBrand = Color(0xFF4285F4);
  static const Color mapCanvas = Color(0xFFEDF5FE);
  static const Color glassSurface = Color(0xF7FFFFFF);
  static const Color glassTint = Color(0xEBF6FAFF);
  static const Color glassHighlight = Color(0x2EFFFFFF);
  static const Color glassSelected = Color(0x3DFFFFFF);
  static const Color shadowSubtle = Color(0x12000000);
  static const Color shadowFloating = Color(0x1F142540);
  static const Color shadowAccent = Color(0x1C5B93D2);
  static const Color accentOverlay = Color(0x1F007AFF);
  static const Color scrim = Color(0x66101B3B);
  static const Color mediaScrim = Color(0xD9000000);
  static const Color mediaLabelMuted = Color(0xB3FFFFFF);
  static const Color mediaLabelSecondary = Color(0x99FFFFFF);
  static const Color mediaLabelDim = Color(0x8AFFFFFF);
  static const Color mediaLabelFaint = Color(0x61FFFFFF);
  static const Color mediaShadow = Color(0x8A000000);
  static const Color strongShadow = Color(0xDD000000);
  static const Color transparent = Color(0x00000000);
  static const Color aiAccentStart = Color(0xFF56A5FF);
  static const Color aiAccentEnd = Color(0xFFAC5BFF);
  static const Color gradientHighlight = Color(0x708CE5FF);
  static const Color gradientTint = Color(0xFFD5EDFF);
  static const Color chartBlue = Color(0xFF1D64EC);
  static const Color chartPurple = Color(0xFF8B5CF6);
  static const Color chartGreen = Color(0xFF10B981);
  static const Color chartAmber = Color(0xFFF59E0B);

  // Dark palette is defined now so components stay semantic during migration.
  // AppTheme.dark is available for verification; production remains light-only
  // until the Visitor screens no longer contain hard-coded light surfaces.
  static const Color darkBgPrimary = Color(0xFF1C1C1E);
  static const Color darkBgSecondary = Color(0xFF000000);
  static const Color darkBgElevated = Color(0xFF2C2C2E);
  static const Color darkBgTint = Color(0xFF102A43);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0x99EBEBF5);
  static const Color darkTextTertiary = Color(0x4DEBEBF5);
  static const Color darkSeparator = Color(0x993C3C43);
  static const Color darkSeparatorOpaque = Color(0xFF38383A);
  static const Color darkBorderSubtle = Color(0x33FFFFFF);

  // Geometry: a small, deliberate scale instead of per-widget radii.
  static const double radiusControlValue = 12;
  static const double radiusButtonValue = 12;
  static const double radiusCardValue = 16;
  static const double radiusSheetValue = 24;
  static const BorderRadius radiusControl = BorderRadius.all(
    Radius.circular(radiusControlValue),
  );
  static const BorderRadius radiusButton = BorderRadius.all(
    Radius.circular(radiusButtonValue),
  );
  static const BorderRadius radiusCard = BorderRadius.all(
    Radius.circular(radiusCardValue),
  );
  static const BorderRadius radiusSheet = BorderRadius.vertical(
    top: Radius.circular(radiusSheetValue),
  );

  // Layout and interaction.
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space28 = 28;
  static const double space32 = 32;
  static const double space40 = 40;
  static const double pageInset = space16;
  static const double minimumTouchTarget = 44;
  static const double controlHeight = 44;
  static const double sheetHandleWidth = 36;
  static const double searchHeight = 44;
  static const double mapControlSize = 48;

  // Motion respects Reduce Motion at the call site.
  static const Duration motionFast = Duration(milliseconds: 120);
  static const Duration motionStandard = Duration(milliseconds: 200);
  static const Duration motionPage = Duration(milliseconds: 300);
  static const Curve motionCurve = Curves.easeOutCubic;

  // Đổ bóng mờ dịu.
  static const List<BoxShadow> shadowSoft = <BoxShadow>[
    BoxShadow(
      color: Color(0x0A000000), // Black at 4% opacity.
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];
}

/// WayFlo Step 0 typography using the platform font.
abstract final class WayFloTypography {
  // Shared type scale for screens that need a custom role.
  static const double smallLabelSize = 11;
  static const double captionSize = 12;
  static const double footnoteSize = 13;
  static const double compactBodySize = 14;
  static const double subheadlineSize = 15;
  static const double calloutSize = 16;
  static const double bodySize = 16;
  static const double headlineSize = 17;
  static const double cardTitleSize = 18;
  static const double title3Size = 20;
  static const double title2Size = 22;
  static const double compactTitleSize = 23;
  static const double sectionTitleSize = 24;
  static const double pageTitleSize = 26;
  static const double title1Size = 28;
  static const double displaySmallSize = 30;
  static const double displayMediumSize = 32;
  static const double largeTitleSize = 34;
  static const double displayLargeSize = 36;

  static const thin = FontWeight.w100;
  static const extraLight = FontWeight.w200;
  static const light = FontWeight.w300;
  static const regular = FontWeight.w400;
  static const medium = FontWeight.w500;
  static const semibold = FontWeight.w600;
  static const bold = FontWeight.w700;
  static const extraBold = FontWeight.w800;
  static const black = FontWeight.w900;

  static const TextStyle largeTitle = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.largeTitleSize,
    height: 41 / 34,
    fontWeight: WayFloTypography.bold,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle title1 = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.title1Size,
    height: 34 / 28,
    fontWeight: WayFloTypography.bold,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle title2 = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.title2Size,
    height: 28 / 22,
    fontWeight: WayFloTypography.bold,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle title3 = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.title3Size,
    height: 25 / 20,
    fontWeight: WayFloTypography.semibold,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle headline = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.headlineSize,
    height: 22 / 17,
    fontWeight: WayFloTypography.semibold,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle body = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.bodySize,
    height: 22 / 16,
    fontWeight: WayFloTypography.regular,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle button = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: bodySize,
    height: 22 / 16,
    fontWeight: semibold,
  );
  static const TextStyle callout = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.calloutSize,
    height: 21 / 16,
    fontWeight: WayFloTypography.regular,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle subheadline = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.subheadlineSize,
    height: 20 / 15,
    fontWeight: WayFloTypography.regular,
    color: WayFloTokens.textSecondary,
  );
  static const TextStyle footnote = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.footnoteSize,
    height: 18 / 13,
    fontWeight: WayFloTypography.regular,
    color: WayFloTokens.textSecondary,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: WayFloTypography.footnoteSize,
    height: 18 / 13,
    fontWeight: WayFloTypography.medium,
    color: WayFloTokens.textSecondary,
  );
}

abstract final class WfDashColors {
  static const text = WayFloTokens.ink;
  static const textSecondary = WayFloTokens.textMuted;
  static const primary = WayFloTokens.actionBlue;
  static const background = WayFloTokens.bgSecondary;
  static const cardBackground = WayFloTokens.bgPrimary;
  static const cardBorder = WayFloTokens.surfaceBorder;

  static const hoverBackground = WayFloTokens.bgTint; // trạng thái nhấn / rê
  static const selectedBackground = WayFloTokens.selectedFill;

  // Nền xanh nhạt từ nhạt tới đậm (icon tile, ảnh, thẻ nổi bật).
  static const tint50 = WayFloTokens.bgTint;
  static const tint100 = WayFloTokens.bgTint;
  static const tint200 = WayFloTokens.selectedFill;
  static const tint300 = WayFloTokens.selectedFill;

  static const success = WayFloTokens.successText;
  static const successBackground = WayFloTokens.successFill;
  static const danger = WayFloTokens.destructive;
  static const dangerBackground = WayFloTokens.dangerFill;

  static const track = WayFloTokens.selectedFill; // rãnh vòng / thanh tiến độ

  // Gradient nút chính và huy hiệu AI.
  static const actionFrom = WayFloTokens.brandBlue;
  static const actionTo = WayFloTokens.actionPressed;
  static const aiFrom = WayFloTokens.aiAccentStart;
  static const aiTo = WayFloTokens.aiAccentEnd;

  // Màu phân biệt từng toà nhà / chuỗi dữ liệu.
  static const series = <Color>[
    WayFloTokens.chartBlue,
    WayFloTokens.chartPurple,
    WayFloTokens.chartGreen,
    WayFloTokens.chartAmber,
  ];

  // Nền kính mờ (header, thẻ nổi).
  static const glass = WayFloTokens.glassSurface; // 97%
  static const glassTint = WayFloTokens.glassTint; // 92%
  static const headerBackground = WayFloTokens.glassHighlight; // 18%
}

abstract final class WfDashRadius {
  /// Shared radius for legacy controls.
  static const double base = WayFloTokens.radiusControlValue;
  static const BorderRadius all = BorderRadius.all(Radius.circular(base));

  /// Mục bên trong nhóm segmented: bo khung trừ padding để đồng tâm.
  static const double segmentedItem = 4.0;
}

abstract final class WfDashSpace {
  static const double cardPadding = 16.0;
  static const double cardGap = 12.0;
  static const double pageGutter = 16.0;
  static const double filterGap = 8.0;
}

abstract final class WfDashSize {
  static const double touchTarget = 44.0;
  static const double menuItemHeight = 48.0;
  static const double bottomNavigation = 64.0;
  static const double filterControlHeight =
      44.0; // ô tìm kiếm, dropdown lọc, nút trên thanh lọc
  static const double tableHeaderHeight = 40.0;
  static const double tableRowHeight = 56.0;
  static const double tableCellPaddingX = 16.0;
  static const double tableCellPaddingY = 8.0;
  static const double border = 1.0;
}

abstract final class WfDashSegmented {
  static const background = WayFloTokens.bgSecondary;
  static const border = WayFloTokens.surfaceBorder;
  static const double padding = 4.0;
  static const double gap = 4.0;

  /// Visual height only. Each interactive item must have its own >=44px hit area.
  static const double itemHeight = 36.0;
  static const double itemPaddingX = 14.0;
  static const text = WfDashColors.textSecondary;
  static const activeBackground = WfDashColors.primary;
  static const activeText = WayFloTokens.bgPrimary;
  static const countBackground = WayFloTokens.surfaceBorder;
  static const countActiveBackground = WayFloTokens.glassSelected; // trắng 24%
  static const double countHeight = 24.0;
  static const double countRadius = WfDashRadius.segmentedItem;
}

abstract final class WfDashPagination {
  static const double hitSize = WfDashSize.touchTarget;
  static const double size = 36.0; // web 32, mobile tăng cho dễ chạm
  static const double gap = 6.0;
  static const border = WfDashColors.cardBorder;
  static const background = WayFloTokens.bgPrimary;
  static const text = WfDashColors.textSecondary;
  static const activeBackground = WfDashColors.primary;
  static const activeText = WayFloTokens.bgPrimary;
  static const double radius = WfDashRadius.base;
}

/// Compatibility text roles using WayFlo colors and the platform font.
abstract final class WfDashType {
  static const pageTitle = TextStyle(
    fontSize: WayFloTypography.sectionTitleSize, // web 28/36
    height: 32 / 24,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
  );
  static const cardTitle = TextStyle(
    fontSize: WayFloTypography.calloutSize,
    height: 24 / 16,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
  );
  static const metric = TextStyle(
    fontSize: WayFloTypography.displayLargeSize, // web 44/52
    height: 44 / 36,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const metricSmall = TextStyle(
    fontSize: WayFloTypography.title1Size, // web 32/40
    height: 36 / 28,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const body = TextStyle(
    fontSize: WayFloTypography.compactBodySize,
    height: 22 / 14,
    fontWeight: WayFloTypography.regular,
    color: WfDashColors.text,
  );
  static const button = TextStyle(
    fontSize: WayFloTypography.compactBodySize,
    height: 22 / 14,
    fontWeight: WayFloTypography.medium,
  );
  static const caption = TextStyle(
    fontSize: WayFloTypography.captionSize,
    height: 18 / 12,
    fontWeight: WayFloTypography.regular,
    color: WfDashColors.textSecondary,
  );

  /// Ô nhập: 16 để iOS không tự phóng to khi focus.
  static const input = TextStyle(
    fontSize: WayFloTypography.calloutSize,
    height: 24 / 16,
    fontWeight: WayFloTypography.regular,
    color: WfDashColors.text,
  );
}

/// Bóng của card; giống web nhưng nhẹ hơn.
abstract final class WfDashShadows {
  static const card = <BoxShadow>[
    BoxShadow(
      color: WayFloTokens.shadowFloating,
      blurRadius: 18.0,
      offset: Offset(0.0, 6.0),
    ),
    BoxShadow(
      color: WayFloTokens.shadowSubtle,
      blurRadius: 4.0,
      offset: Offset(0.0, 1.0),
    ),
  ];
}

/// Ví dụ dùng: card chuẩn.
BoxDecoration wfDashCardDecoration() => BoxDecoration(
  color: WfDashColors.cardBackground,
  border: Border.all(color: WfDashColors.cardBorder, width: WfDashSize.border),
  borderRadius: WfDashRadius.all,
  boxShadow: WfDashShadows.card,
);

// Pilot v2, based on FE origin/develop 53ef9ae and docs/design-review.
// Scoped to entry screens; the global app theme is unchanged.
// New choices below are mobile proposals, not claims of exact CSS extraction.

/// Keep bright dashboard trend colors above; use these for readable state text.
abstract final class WfDashSemantic {
  static const successText = WayFloTokens.successText;
  static const successBorder = WayFloTokens.successBorder;
  static const dangerText = WayFloTokens.dangerText;
  static const dangerBorder = WayFloTokens.dangerBorder;
  static const warningText = WayFloTokens.warningText;
  static const warningBackground = WayFloTokens.warningFill;
  static const warningBorder = WayFloTokens.warningBorder;
  static const infoText = WayFloTokens.info;
  static const infoBackground = WayFloTokens.bgTint;
  static const infoBorder = WayFloTokens.lightAccent;
  static const neutralText = WfDashColors.textSecondary;
  static const neutralBackground = WayFloTokens.bgSecondary;
  static const disabledBackground = WayFloTokens.loadingFill;
  static const disabledText = WayFloTokens.textMuted;
  static const placeholder = WayFloTokens.textMuted;
  static const inputBorder = WayFloTokens.controlBorder;
  static const focus = WfDashColors.primary;
  static const inverse = WayFloTokens.bgPrimary;
  static const divider = WfDashColors.cardBorder;
}

abstract final class WfDashTypography {
  static const fontFamily = WayFloTokens.fontFamily;
  static const sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: WayFloTypography.title3Size,
    height: 28 / 20,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
  );
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: WayFloTypography.compactBodySize,
    height: 22 / 14,
    fontWeight: WayFloTypography.medium,
    color: WfDashColors.text,
  );
  static const listTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: WayFloTypography.calloutSize,
    height: 24 / 16,
    fontWeight: WayFloTypography.semibold,
    color: WfDashColors.text,
  );
  static const navigationLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: WayFloTypography.captionSize,
    height: 18 / 12,
    fontWeight: WayFloTypography.medium,
  );
  static const statusLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: WayFloTypography.captionSize,
    height: 18 / 12,
    fontWeight: WayFloTypography.semibold,
  );
  static const helper = WfDashType.caption;
  static const error = TextStyle(
    fontFamily: fontFamily,
    fontSize: WayFloTypography.captionSize,
    height: 18 / 12,
    color: WfDashSemantic.dangerText,
  );
  static const double letterSpacing = 0;
  // No text-scale cap; dimensions are minima, not fixed clipping constraints.
}

enum WfDashButtonVariant { primary, secondary, soft, danger, text }

abstract final class WfDashButtons {
  static const double minHeight = 48;
  static const double compactMinHeight = 44;
  static const double horizontalPadding = 20;
  static const double verticalPadding = 12;
  static const double iconSize = 20;
  static const double iconGap = 8;
  static const double radius = WfDashRadius.base;
  static const primaryText = WayFloTokens.bgPrimary;
  static const secondaryText = WayFloTokens.ink;
  static const secondaryIcon = WayFloTokens.brandBlue;
  static const primaryBorder = WayFloTokens.lightAccent;
  static const secondaryBorder = WayFloTokens.surfaceBorder;
  static const dangerBorder = WayFloTokens.destructive;
  static const dangerText = WayFloTokens.dangerText;
  static const pressedOverlay = WayFloTokens.accentOverlay;
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [WfDashColors.actionFrom, WfDashColors.actionTo],
  );
  static const primarySheen = RadialGradient(
    center: Alignment.topRight,
    radius: 1.2,
    colors: [WayFloTokens.gradientHighlight, WayFloTokens.transparent],
  );
  static const secondary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [WayFloTokens.bgPrimary, WayFloTokens.bgTint],
  );
  static const secondarySheen = RadialGradient(
    center: Alignment.bottomRight,
    radius: 1.2,
    colors: [WayFloTokens.gradientTint, WayFloTokens.transparent],
  );
  static const danger = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [WayFloTokens.bgPrimary, WayFloTokens.bgSecondary],
  );
  static const disabledBackground = WfDashSemantic.disabledBackground;
  static const disabledText = WfDashSemantic.disabledText;
  static const double pressedScale = .98;
  static const shadow = <BoxShadow>[
    BoxShadow(
      color: WayFloTokens.shadowAccent,
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];
  // Loading keeps width/label context, announces progress, blocks duplicate submit.
  // Disabled: no shadow/press animation. Text buttons have no painted surface.
}

abstract final class WfDashInput {
  static const double minHeight = 48;
  static const double filterMinHeight = 44;
  static const double horizontalPadding = 14;
  static const double verticalPadding = 12;
  static const double labelGap = 6;
  static const double helperGap = 4;
  static const double iconSize = 20;
  static const double borderWidth = 1;
  static const double focusBorderWidth = 2;
  static const double multilineMinHeight = 120;
  static const background = WayFloTokens.bgPrimary;
  static const border = WfDashSemantic.inputBorder;
  static const focusedBorder = WfDashSemantic.focus;
  static const errorBorder = WfDashSemantic.dangerText;
  static const disabledBackground = WfDashSemantic.disabledBackground;
  static const placeholder = WfDashSemantic.placeholder;
  static const radius = WfDashRadius.all;
  // Persistent labels, multiline errors; never rely on color alone.
  // Password visibility state belongs to each field independently.
}

enum WfDashStatusTone { success, warning, danger, info, neutral }

class WfDashStatusPalette {
  const WfDashStatusPalette(this.text, this.background, this.border);
  final Color text, background, border;
}

abstract final class WfDashStatus {
  static const double minHeight = 24;
  static const double paddingX = 8;
  static const double paddingY = 3;
  static const double iconSize = 14;
  static const double dotSize = 6;
  static const palettes = <WfDashStatusTone, WfDashStatusPalette>{
    WfDashStatusTone.success: WfDashStatusPalette(
      WfDashSemantic.successText,
      WfDashColors.successBackground,
      WfDashSemantic.successBorder,
    ),
    WfDashStatusTone.warning: WfDashStatusPalette(
      WfDashSemantic.warningText,
      WfDashSemantic.warningBackground,
      WfDashSemantic.warningBorder,
    ),
    WfDashStatusTone.danger: WfDashStatusPalette(
      WfDashSemantic.dangerText,
      WfDashColors.dangerBackground,
      WfDashSemantic.dangerBorder,
    ),
    WfDashStatusTone.info: WfDashStatusPalette(
      WfDashSemantic.infoText,
      WfDashSemantic.infoBackground,
      WfDashSemantic.infoBorder,
    ),
    WfDashStatusTone.neutral: WfDashStatusPalette(
      WfDashSemantic.neutralText,
      WfDashSemantic.neutralBackground,
      WfDashColors.cardBorder,
    ),
  };
  // Tone does not grant permission or change BE state; always show a label/icon.
}

abstract final class WfDashNavigation {
  static const double appBarMinHeight = 56;
  static const double bottomBarMinHeight = WfDashSize.bottomNavigation;
  static const double iconSize = 24;
  static const double iconLabelGap = 4;
  static const double hitSize = 44;
  static const background = WfDashColors.glass;
  static const activeBackground = WfDashColors.selectedBackground;
  static const activeText = WfDashColors.primary;
  static const inactiveText = WfDashColors.textSecondary;
  static const border = WfDashColors.cardBorder;
  static const radius = WfDashRadius.all;
  // Bar heights exclude system safe areas. No nav on pushed detail/form pages.
  // Preserve tab/camera/scroll state; do not refetch solely to animate a tab.
}

abstract final class WfDashOverlays {
  static const scrim = WayFloTokens.scrim;
  static const background = WayFloTokens.bgPrimary;
  static const double radius = 8;
  static const double dialogMaxWidth = 560;
  static const double horizontalInset = 16;
  static const double padding = 20;
  static const double menuItemMinHeight = 48;
  static const double sheetMaxHeightFraction = .9;
  static const double keyboardGap = 12;
  static const double focusRingWidth = 2;
  static const double focusRingOffset = 2;
  static const floatingShadow = <BoxShadow>[
    BoxShadow(
      color: WayFloTokens.shadowFloating,
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
  // Bounded scrolling + keyboard insets + safe area, never fixed content height.
  // Confirm destructive operations; surface real errors, never success on failure.
}

abstract final class WfDashMotion {
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 180);
  static const page = Duration(milliseconds: 280);
  static const easeOut = Cubic(.16, 1, .3, 1);
  static const standard = Cubic(.2, 0, 0, 1);
  static Duration duration(Duration value, {required bool reduceMotion}) =>
      reduceMotion ? Duration.zero : value;
  // Static background images: no parallax, looping zoom or full-screen blur.
}

/// Only the four assets registered for the entry pilot; review retains all 13.
abstract final class WfDashBackgrounds {
  static const root = 'assets/backgrounds/entry';
  static const app = '$root/app-soft-blue-portrait.png';
  static const form = '$root/ice-minimal-portrait.png';
  static const mall = '$root/mall-crystal-portrait.png';
  static const saved = '$root/mall-heart-portrait.png';
  static const fallback = WfDashColors.background;
  static const fit = BoxFit.cover;
  static const alignment = Alignment.topCenter;
}

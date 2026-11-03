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
  static const String fontFamily = 'Geist';

  // Semantic colors. Widgets should consume these names instead of raw colors.
  static const Color bgPrimary = Color(0xFFFFFFFF);
  static const Color bgSecondary = Color(0xFFF2F2F7);
  static const Color bgElevated = Color(0xFFFFFFFF);
  static const Color bgTint = Color(0xFFF3F8FF);
  static const Color brandBlue = Color(0xFF007AFF);
  // Darker action blue keeps white button labels at WCAG AA contrast.
  static const Color actionBlue = Color(0xFF0062CC);
  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0x993C3C43);
  static const Color textTertiary = Color(0x4D3C3C43);
  static const Color placeholder = Color(0x4D3C3C43);
  static const Color separator = Color(0x493C3C43);
  static const Color separatorOpaque = Color(0xFFC6C6C8);
  static const Color borderSubtle = Color(0x1A3C3C43);
  static const Color destructive = Color(0xFFFF3B30);
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9500);
  static const Color disabled = Color(0xFFE5E5EA);
  static const Color disabledLabel = Color(0xFF8E8E93);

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
  static const double radiusButtonValue = 14;
  static const double radiusCardValue = 16;
  static const double radiusSheetValue = 28;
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
  static const double controlHeight = 48;
  static const double searchHeight = 52;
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

/// Apple-style type roles, adapted to WayFlo's bundled Geist typeface.
abstract final class WayFloTypography {
  static const TextStyle largeTitle = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 34,
    height: 41 / 34,
    fontWeight: FontWeight.w700,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle title1 = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle title2 = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle title3 = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 20,
    height: 25 / 20,
    fontWeight: FontWeight.w600,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle headline = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w600,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle body = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w400,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle callout = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w400,
    color: WayFloTokens.textPrimary,
  );
  static const TextStyle subheadline = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w400,
    color: WayFloTokens.textSecondary,
  );
  static const TextStyle footnote = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: WayFloTokens.textSecondary,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: WayFloTokens.fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: WayFloTokens.textSecondary,
  );
}

abstract final class WfDashColors {
  static const text = Color(0xFF14213D);
  static const textSecondary = Color(0xFF64748B);
  static const primary = Color(0xFF1664FF);
  static const background = Color(0xFFF5F8FC);
  static const cardBackground = Color(0xFFFFFFFF);
  static const cardBorder = Color(0xFFD3E0F1);

  static const hoverBackground = Color(0xFFEEF4FF); // trạng thái nhấn / rê
  static const selectedBackground = Color(0xFFE4EEFF);

  // Nền xanh nhạt từ nhạt tới đậm (icon tile, ảnh, thẻ nổi bật).
  static const tint50 = Color(0xFFF3FAFF);
  static const tint100 = Color(0xFFEAF3FF);
  static const tint200 = Color(0xFFDCEEFF);
  static const tint300 = Color(0xFFBDD8F8);

  static const success = Color(0xFF05A545);
  static const successBackground = Color(0xFFEAFBF1);
  static const danger = Color(0xFFEF334A);
  static const dangerBackground = Color(0xFFFFF1F3);

  static const track = Color(0xFFD9E7FF); // rãnh vòng / thanh tiến độ

  // Gradient nút chính và huy hiệu AI.
  static const actionFrom = Color(0xFF1166FF);
  static const actionTo = Color(0xFF0049EE);
  static const aiFrom = Color(0xFF56A5FF);
  static const aiTo = Color(0xFFAC5BFF);

  // Màu phân biệt từng toà nhà / chuỗi dữ liệu.
  static const series = <Color>[
    Color(0xFF1D64EC),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
  ];

  // Nền kính mờ (header, thẻ nổi).
  static const glass = Color(0xF7FFFFFF); // 97%
  static const glassTint = Color(0xEBF6FAFF); // 92%
  static const headerBackground = Color(0x2EFFFFFF); // 18%
}

abstract final class WfDashRadius {
  /// Mức bo chung cho mọi khối.
  static const double base = 8.0;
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
  static const background = Color(0xFFF4F7FC);
  static const border = Color(0xFFE3EAF3);
  static const double padding = 4.0;
  static const double gap = 4.0;

  /// Visual height only. Each interactive item must have its own >=44px hit area.
  static const double itemHeight = 36.0;
  static const double itemPaddingX = 14.0;
  static const text = WfDashColors.textSecondary;
  static const activeBackground = WfDashColors.primary;
  static const activeText = Colors.white;
  static const countBackground = Color(0xFFE3E9F2);
  static const countActiveBackground = Color(0x3DFFFFFF); // trắng 24%
  static const double countHeight = 24.0;
  static const double countRadius = WfDashRadius.segmentedItem;
}

abstract final class WfDashPagination {
  static const double hitSize = WfDashSize.touchTarget;
  static const double size = 36.0; // web 32, mobile tăng cho dễ chạm
  static const double gap = 6.0;
  static const border = WfDashColors.cardBorder;
  static const background = Colors.white;
  static const text = WfDashColors.textSecondary;
  static const activeBackground = WfDashColors.primary;
  static const activeText = Colors.white;
  static const double radius = WfDashRadius.base;
}

/// Chữ dùng font của app (Geist); web dùng Inter. Màu mặc định theo token.
abstract final class WfDashType {
  static const pageTitle = TextStyle(
    fontSize: 24.0, // web 28/36
    height: 32 / 24,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
  );
  static const cardTitle = TextStyle(
    fontSize: 16.0,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
  );
  static const metric = TextStyle(
    fontSize: 36.0, // web 44/52
    height: 44 / 36,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const metricSmall = TextStyle(
    fontSize: 28.0, // web 32/40
    height: 36 / 28,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const body = TextStyle(
    fontSize: 14.0,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
    color: WfDashColors.text,
  );
  static const button = TextStyle(
    fontSize: 14.0,
    height: 22 / 14,
    fontWeight: FontWeight.w500,
  );
  static const caption = TextStyle(
    fontSize: 12.0,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    color: WfDashColors.textSecondary,
  );

  /// Ô nhập: 16 để iOS không tự phóng to khi focus.
  static const input = TextStyle(
    fontSize: 16.0,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: WfDashColors.text,
  );
}

/// Bóng của card; giống web nhưng nhẹ hơn.
abstract final class WfDashShadows {
  static const card = <BoxShadow>[
    BoxShadow(
      color: Color(0x16214E8A),
      blurRadius: 18.0,
      offset: Offset(0.0, 6.0),
    ),
    BoxShadow(
      color: Color(0x0A1664FF),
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
  static const successText = Color(0xFF15803D);
  static const successBorder = Color(0xFFBBF7D0);
  static const dangerText = Color(0xFFB91C1C);
  static const dangerBorder = Color(0xFFFECACA);
  static const warningText = Color(0xFF92400E);
  static const warningBackground = Color(0xFFFFFBEB);
  static const warningBorder = Color(0xFFFDE68A);
  static const infoText = Color(0xFF1D4ED8);
  static const infoBackground = Color(0xFFEFF6FF);
  static const infoBorder = Color(0xFFBFDBFE);
  static const neutralText = WfDashColors.textSecondary;
  static const neutralBackground = Color(0xFFF1F5F9);
  static const disabledBackground = Color(0xFFE2E8F0);
  static const disabledText = Color(0xFF64748B);
  static const placeholder = Color(0xFF64748B);
  static const inputBorder = Color(0xFF7C91B0);
  static const focus = WfDashColors.primary;
  static const inverse = Colors.white;
  static const divider = WfDashColors.cardBorder;
}

abstract final class WfDashTypography {
  static const fontFamily =
      'Geist'; // retain bundled Mobile font; Owner uses Inter
  static const sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
  );
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w500,
    color: WfDashColors.text,
  );
  static const listTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: WfDashColors.text,
  );
  static const navigationLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
  );
  static const statusLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w600,
  );
  static const helper = WfDashType.caption;
  static const error = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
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
  static const primaryText = Colors.white;
  static const secondaryText = Color(0xFF122B60);
  static const secondaryIcon = Color(0xFF086AFF);
  static const primaryBorder = Color(0xFF63CAFF);
  static const secondaryBorder = Color(0xFFD6E8FF);
  static const dangerBorder = Color(0xFFFFC3CF);
  static const dangerText = Color(0xFFD8213E);
  static const pressedOverlay = Color(0x140A399F);
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [WfDashColors.actionFrom, WfDashColors.actionTo],
  );
  static const primarySheen = RadialGradient(
    center: Alignment.topRight,
    radius: 1.2,
    colors: [Color(0x708CE5FF), Color(0x008CE5FF)],
  );
  static const secondary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF0F8FF)],
  );
  static const secondarySheen = RadialGradient(
    center: Alignment.bottomRight,
    radius: 1.2,
    colors: [Color(0xFFD5EDFF), Color(0x00D5EDFF)],
  );
  static const danger = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFDFD), Color(0xFFFFF0F3)],
  );
  static const disabledBackground = WfDashSemantic.disabledBackground;
  static const disabledText = WfDashSemantic.disabledText;
  static const double pressedScale = .98;
  static const shadow = <BoxShadow>[
    BoxShadow(color: Color(0x1C5B93D2), blurRadius: 12, offset: Offset(0, 4)),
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
  static const background = Colors.white;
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
  static const scrim = Color(0x66101B3B);
  static const background = Colors.white;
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
    BoxShadow(color: Color(0x1F1F4782), blurRadius: 24, offset: Offset(0, 8)),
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

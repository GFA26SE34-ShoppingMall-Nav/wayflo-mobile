import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'liquid_glass_surface.dart';

/// Shared material for existing dialogs; callers retain their callbacks/routes.
class WayFloGlassFrame extends StatelessWidget {
  static const radius = BorderRadius.all(
    Radius.circular(WayFloTokens.radiusSheetValue),
  );
  const WayFloGlassFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: WayFloTokens.transparent,
    surfaceTintColor: WayFloTokens.transparent,
    elevation: 0,
    shape: const RoundedRectangleBorder(borderRadius: WayFloGlassFrame.radius),
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: LiquidGlassSurface(
        borderRadius: WayFloGlassFrame.radius,
        tint: WayFloTokens.glassTint,
        boxShadow: WayFloTokens.shadowRaisedControl,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    ),
  );
}

class WayFloGlassDialog extends StatelessWidget {
  const WayFloGlassDialog({
    super.key,
    this.title,
    this.content,
    this.actions = const [],
    this.icon = Icons.info_outline_rounded,
    this.tone = WayFloOverlayTone.info,
    this.stackedActions = false,
    this.destructiveAction = false,
  });
  final Widget? title, content;
  final List<Widget> actions;
  final IconData icon;
  final WayFloOverlayTone tone;
  final bool stackedActions, destructiveAction;

  Widget _unwrapped(Widget widget) {
    if (widget is SizedBox && widget.child != null) {
      return _unwrapped(widget.child!);
    }
    if (widget is Center && widget.child != null) {
      return _unwrapped(widget.child!);
    }
    if (widget is Padding && widget.child != null) {
      return _unwrapped(widget.child!);
    }
    return widget;
  }

  Widget _action(Widget widget, {required bool primary}) {
    if (widget is SizedBox && widget.child != null) {
      return _action(widget.child!, primary: primary);
    }
    if (widget is Center && widget.child != null) {
      return _action(widget.child!, primary: primary);
    }
    if (widget is Padding) return _action(widget.child!, primary: primary);
    Widget? label;
    VoidCallback? callback;
    var destructive = destructiveAction && primary;
    if (widget is ButtonStyleButton) {
      label = widget.child;
      callback = widget.onPressed;
      destructive =
          destructive ||
          widget.style?.foregroundColor?.resolve({}) == WayFloTokens.dangerText;
    } else if (widget is CupertinoDialogAction) {
      label = widget.child;
      callback = widget.onPressed;
      destructive = destructive || widget.isDestructiveAction;
    } else {
      return widget;
    }
    final foreground = primary
        ? WayFloTokens.textInverse
        : WayFloTokens.textPrimary;
    final shape = const RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusControl,
    );
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      backgroundColor: destructive
          ? WayFloTokens.dangerText
          : WayFloTokens.brandBlue,
      foregroundColor: foreground,
      shape: shape,
      textStyle: WayFloTypography.button,
    );
    if (primary || destructive) {
      return FilledButton(
        onPressed: callback,
        style: style.copyWith(
          foregroundColor: const WidgetStatePropertyAll(
            WayFloTokens.textInverse,
          ),
        ),
        child: label,
      );
    }
    return TextButton(
      onPressed: callback,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: WayFloTokens.textPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: shape,
        textStyle: WayFloTypography.button,
      ),
      child: label!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      WayFloOverlayTone.info => WayFloTokens.brandBlue,
      WayFloOverlayTone.success => WayFloTokens.successText,
      WayFloOverlayTone.danger => WayFloTokens.dangerText,
    };
    final primaryIndex = actions.indexWhere(
      (a) => _unwrapped(a) is FilledButton,
    );
    final buttons = [
      for (var i = 0; i < actions.length; i++)
        _action(
          actions[i],
          primary: primaryIndex >= 0
              ? i == primaryIndex
              : i == actions.length - 1,
        ),
    ];
    return WayFloGlassFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: 16),
              DefaultTextStyle(
                style: WayFloTypography.title3,
                textAlign: TextAlign.center,
                child: Semantics(header: true, child: title!),
              ),
            ],
            if (content != null) ...[
              const SizedBox(height: 12),
              DefaultTextStyle(
                style: WayFloTypography.body.copyWith(
                  color: WayFloTokens.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
                child: content!,
              ),
            ],
            if (buttons.isNotEmpty) ...[
              const SizedBox(height: 24),
              if (buttons.length == 2 &&
                  !stackedActions &&
                  MediaQuery.textScalerOf(context).scale(16) <= 20)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: buttons[0]),
                    const SizedBox(width: 8),
                    Expanded(child: buttons[1]),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < buttons.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      buttons[i],
                    ],
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

enum WayFloOverlayTone { info, success, danger }

/// Material-only shell. Scroll/form state and keyboard padding stay with callers.
class WayFloGlassSheetSurface extends StatelessWidget {
  const WayFloGlassSheetSurface({
    super.key,
    required this.child,
    this.dismissible = true,
    this.showHandle = true,
  });
  final Widget child;
  final bool dismissible, showHandle;
  @override
  Widget build(BuildContext context) => LiquidGlassSurface(
    borderRadius: WayFloTokens.radiusSheet,
    tint: WayFloTokens.glassTint,
    shadow: false,
    child: Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dismissible || showHandle)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (showHandle)
                        Container(
                          width: WayFloTokens.sheetHandleWidth,
                          height: 4,
                          decoration: BoxDecoration(
                            color: WayFloTokens.separatorOpaque,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      if (dismissible)
                        Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox.square(
                            dimension: 44,
                            child: LiquidGlassSurface(
                              borderRadius: BorderRadius.circular(22),
                              shadow: false,
                              child: IconButton(
                                tooltip: 'Đóng',
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: WayFloTokens.brandBlue,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Flexible(child: child),
          ],
        ),
      ),
    ),
  );
}

Future<T?> showWayFloGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = false,
  bool? showDragHandle,
  Color? backgroundColor,
  Color? barrierColor,
  ShapeBorder? shape,
  AnimationStyle? sheetAnimationStyle,
  BoxConstraints? constraints,
  bool? requestFocus,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: isScrollControlled,
  useSafeArea: useSafeArea,
  isDismissible: isDismissible,
  enableDrag: enableDrag,
  useRootNavigator: useRootNavigator,
  requestFocus: requestFocus,
  backgroundColor: WayFloTokens.transparent,
  barrierColor: barrierColor ?? WayFloTokens.scrim,
  shape: const RoundedRectangleBorder(borderRadius: WayFloTokens.radiusSheet),
  showDragHandle: false,
  constraints: constraints,
  sheetAnimationStyle: sheetAnimationStyle,
  builder: (context) => WayFloGlassSheetSurface(
    dismissible: isDismissible,
    showHandle: enableDrag,
    child: builder(context),
  ),
);

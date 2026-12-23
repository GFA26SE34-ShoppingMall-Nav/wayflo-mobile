import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'liquid_glass_surface.dart';

/// Shared material for existing dialogs; callers retain their callbacks/routes.
class WayFloGlassFrame extends StatelessWidget {
  static const radius = BorderRadius.all(Radius.circular(20));
  const WayFloGlassFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: WayFloTokens.bgPrimary,
    surfaceTintColor: WayFloTokens.transparent,
    elevation: 8,
    shadowColor: WayFloTokens.shadowFloating,
    shape: const RoundedRectangleBorder(borderRadius: WayFloGlassFrame.radius),
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Material(
        color: WayFloTokens.bgPrimary,
        borderRadius: WayFloGlassFrame.radius,
        clipBehavior: Clip.antiAlias,
        child: child,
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
    this.stackedActions = false,
    this.destructiveAction = false,
  });
  final Widget? title, content;
  final List<Widget> actions;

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
    final style =
        FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          backgroundColor: destructive
              ? WayFloTokens.dangerText
              : WayFloTokens.brandBlue,
          foregroundColor: foreground,
          shape: shape,
          textStyle: WayFloTypography.button,
          elevation: 0,
          shadowColor: WayFloTokens.transparent,
          side: BorderSide.none,
        ).copyWith(
          backgroundBuilder: (context, states, child) =>
              child ?? const SizedBox.shrink(),
        );
    if (primary || destructive) {
      return FilledButton(
        onPressed: callback,
        style: style.copyWith(
          foregroundColor: const WidgetStatePropertyAll(
            WayFloTokens.textInverse,
          ),
        ),
        child: DefaultTextStyle.merge(
          textAlign: TextAlign.center,
          child: label!,
        ),
      );
    }
    return OutlinedButton(
      onPressed: callback,
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: WayFloTokens.textPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: shape,
            backgroundColor: WayFloTokens.bgPrimary,
            side: const BorderSide(color: WayFloTokens.controlBorder),
            textStyle: WayFloTypography.button,
          ).copyWith(
            backgroundBuilder: (context, states, child) =>
                child ?? const SizedBox.shrink(),
          ),
      child: DefaultTextStyle.merge(textAlign: TextAlign.center, child: label!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryIndex = destructiveAction
        ? actions.length - 1
        : actions.indexWhere((a) => _unwrapped(a) is FilledButton);
    final orderedActions = [...actions];
    if (actions.length == 2 && primaryIndex == 0) {
      orderedActions
        ..clear()
        ..add(actions[1])
        ..add(actions[0]);
    }
    final buttons = [
      for (var i = 0; i < orderedActions.length; i++)
        _action(
          orderedActions[i],
          primary: primaryIndex >= 0
              ? identical(orderedActions[i], actions[primaryIndex])
              : i == orderedActions.length - 1,
        ),
    ];
    return WayFloGlassFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              DefaultTextStyle(
                style: WayFloTypography.title3,
                textAlign: TextAlign.start,
                child: Semantics(header: true, child: title!),
              ),
            ],
            if (content != null) ...[
              const SizedBox(height: 8),
              DefaultTextStyle(
                style: WayFloTypography.body.copyWith(
                  color: WayFloTokens.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.start,
                child: content!,
              ),
            ],
            if (buttons.isNotEmpty) ...[
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final halfWidth = (constraints.maxWidth - 8) / 2 - 32;
                  bool fits(Widget action) {
                    final button = _unwrapped(action);
                    final label = button is ButtonStyleButton
                        ? button.child
                        : button is CupertinoDialogAction
                        ? button.child
                        : null;
                    if (label is! Text || label.data == null) return false;
                    final painter = TextPainter(
                      text: TextSpan(
                        text: label.data,
                        style: WayFloTypography.button.copyWith(
                          fontFamily: Theme.of(
                            context,
                          ).textTheme.labelLarge?.fontFamily,
                        ),
                      ),
                      textDirection: Directionality.of(context),
                      textScaler: MediaQuery.textScalerOf(context),
                      maxLines: 1,
                    )..layout();
                    final result = painter.width <= halfWidth;
                    painter.dispose();
                    return result;
                  }

                  if (buttons.length == 2 &&
                      !stackedActions &&
                      orderedActions.every(fits)) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: buttons[0]),
                        const SizedBox(width: 8),
                        Expanded(child: buttons[1]),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < buttons.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        buttons[i],
                      ],
                    ],
                  );
                },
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: WayFloTokens.bgPrimary,
      borderRadius: WayFloTokens.radiusSheet,
    ),
    child: Material(
      color: WayFloTokens.bgPrimary,
      borderRadius: WayFloTokens.radiusSheet,
      clipBehavior: Clip.antiAlias,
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
  bool useFlutterOnlyGlass = false,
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
  builder: (context) {
    final surface = WayFloGlassSheetSurface(
      dismissible: isDismissible,
      showHandle: enableDrag,
      child: Builder(builder: builder),
    );
    if (!useFlutterOnlyGlass) return surface;
    return LiquidGlassPerformanceScope(
      allowBackdropBlur: false,
      interceptPointers: false,
      child: surface,
    );
  },
);

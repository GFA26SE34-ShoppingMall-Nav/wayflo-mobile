import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';
export 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// Scoped to the four pilot entry screens, never changes the global app theme.
class DashEntryPage extends StatelessWidget {
  const DashEntryPage({
    super.key,
    required this.child,
    this.footer,
    this.background = 'app-soft-blue-portrait.png',
    this.padding = const EdgeInsets.all(16),
    this.backgroundOpacity = 1,
    this.backgroundAlignment = Alignment.topCenter,
    this.centerContent = false,
    this.header,
    this.plainBackground = false,
  });
  final Widget child;
  final Widget? footer;
  final String background;
  final EdgeInsets padding;
  final double backgroundOpacity;
  final Alignment backgroundAlignment;
  final bool centerContent;

  /// Auth pages: fixed header and edge-to-edge form over the page artwork.
  final Widget? header;

  /// Forms with dense text use the solid page color for clear reading.
  final bool plainBackground;

  @override
  Widget build(BuildContext context) {
    final theme = DashVisitorTheme.themeData(Theme.of(context));
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: WfDashColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Full viewport size stays stable when the keyboard opens.
            if (!plainBackground)
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                height: MediaQuery.sizeOf(context).height,
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: backgroundOpacity,
                    child: Image.asset(
                      'assets/backgrounds/entry/$background',
                      key: const ValueKey('entry-background-image'),
                      fit: BoxFit.cover,
                      alignment: backgroundAlignment,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              ),
            if (header != null)
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(WfDashSpace.pageGutter),
                      child: header!,
                    ),
                    Expanded(
                      child: ColoredBox(
                        key: const ValueKey('auth-body-background'),
                        color: Colors.transparent,
                        child: LayoutBuilder(
                          builder: (context, box) => SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            child: ConstrainedBox(
                              key: const ValueKey('auth-fullwidth-surface'),
                              constraints: BoxConstraints(
                                minHeight: box.maxHeight,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  WfDashSpace.pageGutter,
                                ),
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480,
                                    ),
                                    child: child,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: padding,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: centerContent
                                  ? (box.maxHeight - padding.vertical).clamp(
                                      0.0,
                                      double.infinity,
                                    )
                                  : 0,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 480,
                                ),
                                child: child,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (footer != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: footer,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DashEntryButton extends StatelessWidget {
  const DashEntryButton(
    this.label, {
    super.key,
    this.onPressed,
    this.outlined = false,
    this.loading = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outlined, loading;
  final Widget? icon;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    Widget button({required ButtonStyle style, required Widget child}) =>
        outlined
        ? OutlinedButton(
            onPressed: enabled ? onPressed : null,
            style: style,
            child: child,
          )
        : ElevatedButton(
            onPressed: enabled ? onPressed : null,
            style: style,
            child: child,
          );
    return SizedBox(
      width: double.infinity,
      child: button(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: WfDashRadius.all),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(
              color: !enabled
                  ? WfDashColors.cardBorder
                  : outlined
                  ? WfDashButtons.secondaryBorder
                  : WfDashButtons.primaryBorder,
            ),
          ),
          foregroundColor: WidgetStatePropertyAll(
            !enabled
                ? WfDashButtons.disabledText
                : outlined
                ? WfDashButtons.secondaryText
                : Colors.white,
          ),
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          textStyle: WidgetStatePropertyAll(
            WfDashType.button.copyWith(fontFamily: 'Geist'),
          ),
          backgroundBuilder: (context, states, child) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: WfDashRadius.all,
              color: enabled ? null : WfDashButtons.disabledBackground,
              gradient: !enabled
                  ? null
                  : outlined
                  ? WfDashButtons.secondary
                  : WfDashButtons.primary,
              boxShadow: enabled ? WfDashButtons.shadow : null,
            ),
            child: child,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
            ] else if (icon != null) ...[
              icon!,
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

class DashEntryBrand extends StatelessWidget {
  const DashEntryBrand({super.key, this.size = 26});
  final double size;
  @override
  Widget build(BuildContext context) => Text(
    'WayFlo',
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: 'Geist',
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: WfDashColors.primary,
      letterSpacing: -.5,
    ),
  );
}

Widget dashEntryBack(BuildContext context) => IconButton(
  tooltip: 'Quay lại',
  onPressed: () => Navigator.maybePop(context),
  icon: const Icon(Icons.arrow_back, size: 22, color: WfDashColors.text),
);

Widget dashEntryLabel(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(text, style: WfDashTypography.label),
);

InputDecoration dashEntryInput({
  required String hint,
  required IconData icon,
  Widget? suffix,
  String? error,
}) => InputDecoration(
  hintText: hint,
  prefixIcon: Icon(icon, size: 20, color: WfDashColors.textSecondary),
  suffixIcon: suffix,
  errorText: error,
);

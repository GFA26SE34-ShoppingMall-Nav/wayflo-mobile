import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// Visitor content chrome only. The Home shell owns the original tab bar.
class VisitorFlowScaffold extends StatelessWidget {
  const VisitorFlowScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottom,
    this.backgroundColor = WayFloTokens.transparent,
    this.extendBodyBehindAppBar = false,
  });

  final PreferredSizeWidget? appBar;
  final Widget? body, bottom;
  final Color backgroundColor;
  final bool extendBodyBehindAppBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: backgroundColor,
    extendBodyBehindAppBar: extendBodyBehindAppBar,
    appBar: appBar,
    body: body,
    bottomNavigationBar: bottom,
  );
}

class VisitorFlowPage extends StatelessWidget {
  const VisitorFlowPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.bottom,
    this.action,
    this.largeHeader = false,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottom, action;
  final bool largeHeader;
  @override
  Widget build(BuildContext context) => VisitorFlowScaffold(
    appBar: largeHeader
        ? null
        : AppBar(
            leading: Navigator.canPop(context) ? const AppBackButton() : null,
            title: Text(title),
            actions: [?action],
            backgroundColor: WayFloTokens.transparent,
            scrolledUnderElevation: 0,
          ),
    bottom: bottom,
    body: SafeArea(
      top: largeHeader,
      bottom: bottom == null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (largeHeader)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: WayFloTypography.title1)),
                  ?action,
                ],
              ),
            ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(subtitle!, style: WayFloTypography.subheadline),
            ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class VisitorFlowCard extends StatelessWidget {
  const VisitorFlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusCard,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

Future<bool> confirmVisitorAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Hủy',
  bool destructive = true,
}) async =>
    await showCupertinoDialog<bool>(
      context: context,
      barrierColor: WayFloTokens.scrim,
      builder: (ctx) => WayFloGlassDialog(
        destructiveAction: destructive,
        icon: destructive
            ? Icons.warning_amber_rounded
            : Icons.info_outline_rounded,
        tone: destructive ? WayFloOverlayTone.danger : WayFloOverlayTone.info,
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: destructive,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ==
    true;

class VisitorAccountMenu extends StatelessWidget {
  const VisitorAccountMenu({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.compact = true,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 52,
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    leading: Icon(icon, size: 22, color: WayFloTokens.brandBlue),
    title: Text(title, style: WayFloTypography.body),
    subtitle: subtitle.isEmpty
        ? null
        : Text(subtitle, style: WayFloTypography.footnote),
    trailing: const Icon(
      Icons.chevron_right,
      size: 20,
      color: WayFloTokens.textTertiary,
    ),
    onTap: onTap,
  );
}

/// A request failure notice; it never claims that cached/offline data exists.
class VisitorConnectionNotice extends StatelessWidget {
  const VisitorConnectionNotice({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
  });
  final String title, message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WayFloTokens.warning.withValues(alpha: .10),
        borderRadius: WayFloTokens.radiusCard,
        border: Border.all(color: WayFloTokens.warning.withValues(alpha: .25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            color: WayFloTokens.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: WayFloTypography.headline),
                const SizedBox(height: 4),
                Text(message, style: WayFloTypography.footnote),
                TextButton(onPressed: onRetry, child: const Text('Thử lại')),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class VisitorStatusBadge extends StatelessWidget {
  const VisitorStatusBadge({
    super.key,
    required this.label,
    required this.status,
    this.showDot = false,
  });
  final String label, status;
  final bool showDot;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'SUBMITTED' => WayFloTokens.warning,
      'IN_PROGRESS' => WayFloTokens.brandBlue,
      'RESOLVED' => WayFloTokens.success,
      'REJECTED' => WayFloTokens.destructive,
      _ => WayFloTokens.textSecondary,
    };
    return Semantics(
      label: 'Trạng thái: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: showDot
              ? BorderRadius.circular(999)
              : WayFloTokens.radiusControl,
        ),
        child: showDot
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 8, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      style: WayFloTypography.caption.copyWith(color: color),
                    ),
                  ),
                ],
              )
            : Text(
                label,
                style: WayFloTypography.caption.copyWith(color: color),
              ),
      ),
    );
  }
}

class VisitorTypingIndicator extends StatefulWidget {
  const VisitorTypingIndicator({super.key});
  @override
  State<VisitorTypingIndicator> createState() => _VisitorTypingIndicatorState();
}

class _VisitorTypingIndicatorState extends State<VisitorTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _reduceMotion = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _motion.stop();
    } else {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Trợ lý đang trả lời',
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: WayFloTokens.radiusCard,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: AnimatedBuilder(
        animation: _motion,
        builder: (_, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var dot = 0; dot < 3; dot++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Opacity(
                  opacity: _reduceMotion
                      ? .6
                      : ((_motion.value * 3).floor() == dot ? 1 : .3),
                  child: const SizedBox.square(
                    dimension: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: WayFloTokens.brandBlue,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

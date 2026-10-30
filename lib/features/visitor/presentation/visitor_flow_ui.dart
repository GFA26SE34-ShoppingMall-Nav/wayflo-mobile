import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';

/// Visitor content chrome only. The Home shell owns the original tab bar.
class VisitorFlowScaffold extends StatelessWidget {
  const VisitorFlowScaffold({super.key, this.appBar, this.body, this.bottom});
  final PreferredSizeWidget? appBar;
  final Widget? body, bottom;
  @override
  Widget build(BuildContext context) => BuildingSkyBackground(
    child: DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: Colors.transparent,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottom,
    ),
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
            title: Text(title),
            actions: [?action],
            backgroundColor: Colors.transparent,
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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: WfDashType.pageTitle)),
                  ?action,
                ],
              ),
            ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(subtitle!, style: WfDashType.caption),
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
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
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
      builder: (ctx) => CupertinoAlertDialog(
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
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    leading: Icon(icon, size: 22, color: WfDashColors.primary),
    title: Text(title, style: WfDashType.body),
    subtitle: subtitle.isEmpty
        ? null
        : Text(subtitle, style: WfDashType.caption),
    trailing: const Icon(
      Icons.chevron_right,
      size: 20,
      color: WfDashColors.textSecondary,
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
        color: const Color(0xFFFFF4DA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            color: Color(0xFF995500),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: WfDashType.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(message, style: WfDashType.caption),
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
  });
  final String label, status;
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'SUBMITTED' => const Color(0xFF995500),
      'IN_PROGRESS' => const Color(0xFF075BBC),
      'RESOLVED' => const Color(0xFF147545),
      'REJECTED' => const Color(0xFFAD2736),
      _ => const Color(0xFF526481),
    };
    return Semantics(
      label: 'Trạng thái: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
                        color: WfDashColors.primary,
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

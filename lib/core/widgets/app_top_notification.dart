import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:async';

import 'package:flutter/material.dart';

enum AppNotificationType { error, success, info }

abstract final class AppTopNotification {
  static OverlayEntry? _currentEntry;

  static void showError(BuildContext context, String message) {
    show(context, message: message, type: AppNotificationType.error);
  }

  static void showSuccess(BuildContext context, String message) {
    show(context, message: message, type: AppNotificationType.success);
  }

  static void showInfo(BuildContext context, String message) {
    show(context, message: message, type: AppNotificationType.info);
  }

  static void show(
    BuildContext context, {
    required String message,
    AppNotificationType type = AppNotificationType.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    _currentEntry?.remove();
    _currentEntry = null;

    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) => _TopNotificationCard(
        message: message,
        type: type,
        duration: duration,
        onDismissed: () {
          if (_currentEntry == entry) {
            entry.remove();
            _currentEntry = null;
          }
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }
}

class _TopNotificationCard extends StatefulWidget {
  const _TopNotificationCard({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismissed,
  });

  final String message;
  final AppNotificationType type;
  final Duration duration;
  final VoidCallback onDismissed;

  @override
  State<_TopNotificationCard> createState() => _TopNotificationCardState();
}

class _TopNotificationCardState extends State<_TopNotificationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: WfDashMotion.page,
      reverseDuration: WfDashMotion.normal,
    );
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(curve);
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(curve);

    _controller.forward();
    _dismissTimer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    _dismissTimer?.cancel();
    if (!mounted) return;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.duration = WfDashMotion.duration(
      WfDashMotion.page,
      reduceMotion: reduceMotion,
    );
    _controller.reverseDuration = WfDashMotion.duration(
      WfDashMotion.normal,
      reduceMotion: reduceMotion,
    );
    if (reduceMotion) _controller.value = 1;
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Align(
              alignment: Alignment.topCenter,
              child: Dismissible(
                key: ValueKey('${widget.type}-${widget.message}'),
                direction: DismissDirection.up,
                onDismissed: (_) => widget.onDismissed(),
                child: Material(
                  color: WayFloTokens.transparent,
                  child: AppNotificationCard(
                    message: widget.message,
                    type: widget.type,
                    floating: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared notice content; inline notices stay flat, transient banners float.
class AppNotificationCard extends StatelessWidget {
  const AppNotificationCard({
    super.key,
    required this.message,
    this.type = AppNotificationType.info,
    this.floating = false,
    this.actionLabel,
    this.onAction,
  }) : assert((actionLabel == null) == (onAction == null));
  final String message;
  final AppNotificationType type;
  final bool floating;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (icon, foreground, background, border) = switch (type) {
      AppNotificationType.error => (
        Icons.error_outline,
        WayFloTokens.dangerText,
        WayFloTokens.dangerFill,
        WayFloTokens.dangerBorder,
      ),
      AppNotificationType.success => (
        Icons.check_circle_outline,
        WayFloTokens.successText,
        WayFloTokens.successFill,
        WayFloTokens.successBorder,
      ),
      AppNotificationType.info => (
        Icons.info_outline,
        WayFloTokens.brandBlue,
        WayFloTokens.selectedFill,
        WayFloTokens.lightAccent,
      ),
    };

    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: const EdgeInsets.symmetric(
        horizontal: WayFloTokens.space12,
        vertical: WayFloTokens.space12,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: WayFloTokens.radiusControl,
        border: Border.all(color: border),
        boxShadow: floating ? WayFloTokens.shadowControl : null,
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: WayFloTokens.space20, color: foreground),
            ),
            const SizedBox(width: WayFloTokens.space12),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: WayFloTypography.subheadline.copyWith(
                      color: foreground,
                      fontWeight: WayFloTypography.medium,
                      height: 1.45,
                    ),
                  ),
                  if (onAction != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: TextButton(
                        onPressed: onAction,
                        style: TextButton.styleFrom(
                          foregroundColor: foreground,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          minimumSize: const Size(44, 44),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: WayFloTypography.subheadline.copyWith(
                            fontWeight: WayFloTypography.semibold,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        child: Text(actionLabel!),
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

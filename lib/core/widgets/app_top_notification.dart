import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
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
    final colors = switch (widget.type) {
      AppNotificationType.error => (
        background: WfDashColors.dangerBackground,
        foreground: WfDashSemantic.dangerText,
        border: WfDashSemantic.dangerBorder,
      ),
      AppNotificationType.success => (
        background: WfDashColors.successBackground,
        foreground: WfDashSemantic.successText,
        border: WfDashSemantic.successBorder,
      ),
      AppNotificationType.info => (
        background: WfDashColors.hoverBackground,
        foreground: WfDashSemantic.infoText,
        border: WfDashSemantic.infoBorder,
      ),
    };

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
            child: Dismissible(
              key: ValueKey('${widget.type}-${widget.message}'),
              direction: DismissDirection.up,
              onDismissed: (_) => widget.onDismissed(),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: WfDashSpace.cardPadding,
                  ),
                  decoration: BoxDecoration(
                    color: colors.background,
                    borderRadius: WfDashRadius.all,
                    border: Border.all(color: colors.border),
                    boxShadow: WfDashOverlays.floatingShadow,
                  ),
                  child: Text(
                    widget.message,
                    style: WfDashTextStyle.button(color: colors.foreground),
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

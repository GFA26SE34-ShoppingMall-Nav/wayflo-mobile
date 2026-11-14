import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

class VisitorEventScaffold extends StatelessWidget {
  const VisitorEventScaffold({
    super.key,
    required this.title,
    required this.body,
    this.largeTitle = false,
    this.searchField,
    this.scrollController,
  });

  final String title;
  final Widget body;
  final bool largeTitle;
  final Widget? searchField;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: WayFloTokens.transparent,
    appBar: WayFloAppBar(
      title: largeTitle ? null : title,
      centerTitle: false,
      backgroundColor: WayFloTokens.transparent,
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: largeTitle
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (scrollController case final controller?)
                  AnimatedBuilder(
                    animation: controller,
                    child: WayFloLargeTitle(title: title),
                    builder: (context, child) {
                      final offset = controller.hasClients
                          ? controller.offset
                          : 0.0;
                      final visible = 1 - (offset / 64).clamp(0.0, 1.0);
                      return ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: visible,
                          child: Opacity(opacity: visible, child: child),
                        ),
                      );
                    },
                  )
                else
                  WayFloLargeTitle(title: title),
                if (searchField != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: searchField,
                  ),
                Expanded(child: body),
              ],
            )
          : body,
    ),
  );
}

class VisitorEventState extends StatelessWidget {
  const VisitorEventState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.actionLabel,
    this.onAction,
  });

  final String title, message;
  final VoidCallback? onRetry;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => WayFloStateView(
    tone: onRetry == null ? WayFloStateTone.empty : WayFloStateTone.error,
    title: title,
    message: message,
    actionLabel: onRetry == null ? actionLabel : 'Thử lại',
    onAction: onRetry ?? onAction,
  );
}

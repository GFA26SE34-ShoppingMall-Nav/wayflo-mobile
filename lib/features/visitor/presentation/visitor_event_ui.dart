import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

class VisitorEventScaffold extends StatelessWidget {
  const VisitorEventScaffold({
    super.key,
    required this.title,
    required this.body,
    this.largeTitle = false,
  });

  final String title;
  final Widget body;
  final bool largeTitle;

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
                WayFloLargeTitle(title: title),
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
  });

  final String title, message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => WayFloStateView(
    tone: onRetry == null ? WayFloStateTone.empty : WayFloStateTone.error,
    title: title,
    message: message,
    actionLabel: onRetry == null ? null : 'Thử lại',
    onAction: onRetry,
  );
}

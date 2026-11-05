import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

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
    backgroundColor: WayFloTokens.bgPrimary,
    appBar: AppBar(
      title: largeTitle ? null : Text(title, style: WayFloTypography.title3),
      toolbarHeight: largeTitle ? WayFloTokens.controlHeight : null,
      leading: largeTitle && Navigator.of(context).canPop()
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(CupertinoIcons.chevron_back),
            )
          : null,
      centerTitle: false,
      backgroundColor: WayFloTokens.bgPrimary,
      foregroundColor: WayFloTokens.brandBlue,
      scrolledUnderElevation: 0,
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: largeTitle
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: WayFloTokens.pageInset,
                  ),
                  child: Text(
                    title,
                    style: WayFloTypography.largeTitle.copyWith(
                      color: WfDashColors.text,
                    ),
                  ),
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
  });

  final String title, message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(WayFloTokens.space32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          onRetry == null ? Icons.event_outlined : Icons.event_busy_outlined,
          size: 40,
          color: WayFloTokens.brandBlue,
        ),
        const SizedBox(height: WayFloTokens.space20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: WayFloTypography.title3,
        ),
        const SizedBox(height: WayFloTokens.space12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: WayFloTypography.body,
        ),
        if (onRetry != null) ...[
          const SizedBox(height: WayFloTokens.space16),
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ],
    ),
  );
}

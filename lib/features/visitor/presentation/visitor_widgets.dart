import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';

class VisitorPage extends StatelessWidget {
  const VisitorPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
    this.background,
  });
  final String title, subtitle;
  final String? background;
  final Widget child;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final content = DiscoveryTheme(
      child: DiscoveryBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const WfDashTextStyle.pageTitle()),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: const WfDashTextStyle.body(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ?action,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
    return background == null
        ? content
        : DashVisitorTheme(background: background, child: content);
  }
}

class VisitorStateCard extends StatelessWidget {
  const VisitorStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => AppStatePanel(
    title: title,
    message: message,
    action: action,
    onAction: onAction,
  );
}

class VisitorPlaceTile extends StatelessWidget {
  const VisitorPlaceTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.icon = Icons.storefront_outlined,
    this.imageUrl,
    this.badge,
    this.showThumbnail = true,
  });
  final String title, subtitle;
  final VoidCallback onTap;
  final IconData icon;
  final String? imageUrl;
  final String? badge;
  final bool showThumbnail;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: dashScopedSurface(context),
    child: Material(
      color: WfDashColors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WfDashRadius.base),
        side: const BorderSide(color: WfDashColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WfDashRadius.base),
        child: Padding(
          padding: const EdgeInsets.all(WfDashSpace.cardPadding),
          child: Row(
            children: [
              if (showThumbnail) ...[
                AppImageThumbnail(
                  url: imageUrl,
                  width: MediaQuery.sizeOf(context).width < 350 ? 88 : 120,
                  height: badge == null ? 104 : 130,
                  icon: icon,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const WfDashTextStyle.cardTitle(
                        color: WfDashColors.text,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const WfDashTextStyle.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        badge!,
                        style: WfDashType.caption.copyWith(
                          color: WfDashColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: WfDashColors.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

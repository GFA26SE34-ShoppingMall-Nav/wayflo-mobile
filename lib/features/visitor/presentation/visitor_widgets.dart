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
    return DashVisitorTheme(
      modern: true,
      background: background ?? 'app-soft-blue-portrait.png',
      child: content,
    );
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
    icon: icon,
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
    this.promotionTitle,
    this.showThumbnail = true,
  });
  final String title, subtitle;
  final VoidCallback onTap;
  final IconData icon;
  final String? imageUrl;
  final String? badge;
  final String? promotionTitle;
  final bool showThumbnail;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: dashScopedSurface(context),
    child: Material(
      color: WfDashColors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: WfDashColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(WfDashSpace.cardPadding),
          child: Row(
            children: [
              if (showThumbnail) ...[
                AppImageThumbnail(
                  url: imageUrl,
                  width: 64,
                  height: 64,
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
                    if (promotionTitle != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Có ưu đãi',
                          style: TextStyle(
                            color: WfDashColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        promotionTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: WfDashColors.primary,
                          fontSize: 14,
                          height: 1.4,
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

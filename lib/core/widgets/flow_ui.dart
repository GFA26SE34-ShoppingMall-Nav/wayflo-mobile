import 'package:flutter/material.dart';
import 'continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/map_poi_identity.dart';

/// Shared compact identity row. Never substitutes another tenant's photograph.
class FlowPoiRow extends StatelessWidget {
  const FlowPoiRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.imageUrl,
    this.badge,
    this.badgeColor,
    this.icon = Icons.storefront_outlined,
    this.catalog = false,
    this.floorLabel,
  });
  final String title, subtitle;
  final String? imageUrl, badge;
  final Color? badgeColor;
  final IconData icon;

  /// Continuous store directory layout; other discovery rows keep their style.
  final bool catalog;
  final String? floorLabel;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: catalog ? 0 : 1),
    child: Material(
      color: floorLabel == null
          ? WayFloTokens.bgPrimary
          : WayFloTokens.transparent,
      borderRadius: BorderRadius.circular(catalog ? 0 : 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: catalog ? 0 : 12,
            vertical: 14,
          ),
          child: Row(
            crossAxisAlignment: catalog
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              if (catalog)
                _CatalogIdentity(
                  name: title,
                  imageUrl: imageUrl,
                  compact: floorLabel != null,
                )
              else if (imageUrl?.trim().isNotEmpty == true)
                AppImageThumbnail(url: imageUrl, width: 56, height: 56)
              else if (mapBrandAsset(title) != null)
                MapPoiIdentity(name: title, size: 56)
              else
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: WfDashColors.tint100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: WfDashColors.primary, size: 26),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: WayFloTypography.headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: WayFloTypography.caption.copyWith(
                        color: WfDashColors.textSecondary,
                      ),
                      maxLines:
                          catalog &&
                              MediaQuery.textScalerOf(context).scale(14) <= 18
                          ? 1
                          : 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (badgeColor ?? WfDashColors.primary)
                              .withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge!,
                          style: WayFloTypography.caption.copyWith(
                            color: badgeColor ?? WfDashColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              if (floorLabel != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .22,
                  ),
                  child: Text(
                    floorLabel!,
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.brandBlue,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(top: catalog ? 0 : 16),
                child: Icon(
                  Icons.chevron_right,
                  color: floorLabel == null
                      ? WfDashColors.primary
                      : WayFloTokens.textSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CatalogIdentity extends StatelessWidget {
  const _CatalogIdentity({
    required this.name,
    this.imageUrl,
    this.compact = false,
  });
  final bool compact;
  final String name;
  final String? imageUrl;

  String get _initials {
    if (name.trim().toLowerCase() == '% arabica') return '%';
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'WF';
    return words
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final asset = mapBrandAsset(name);
    final fallback = Center(
      child: compact
          ? const Icon(
              Icons.storefront_outlined,
              color: WayFloTokens.brandBlue,
              size: WayFloTokens.space24,
            )
          : Text(
              _initials,
              style: WayFloTypography.headline.copyWith(
                color: WfDashColors.primary,
              ),
            ),
    );
    return ExcludeSemantics(
      child: Container(
        width: compact ? WayFloTokens.space40 + WayFloTokens.space16 : 64,
        height: compact ? WayFloTokens.space40 + WayFloTokens.space16 : 64,
        decoration: BoxDecoration(
          color: WayFloTokens.bgTint,
          borderRadius: compact
              ? WayFloTokens.radiusCard
              : BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: imageUrl?.trim().isNotEmpty == true
            ? AppImageThumbnail(
                url: imageUrl,
                width: 64,
                height: 64,
                radius: compact ? WayFloTokens.radiusCardValue : 10,
                decodeWidth: 192,
              )
            : asset != null
            ? Padding(
                padding: const EdgeInsets.all(5),
                child: Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  cacheWidth: 132,
                  errorBuilder: (_, _, _) => fallback,
                ),
              )
            : fallback,
      ),
    );
  }
}

/// Bounded photos for offers/events; text always has a solid reading surface.
class FlowFeedCard extends StatelessWidget {
  const FlowFeedCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
    this.imageUrl,
    this.icon = Icons.local_offer_outlined,
  });
  final String title, subtitle, badge;
  final String? imageUrl;
  final VoidCallback onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: WayFloTokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: WfDashColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imageUrl?.trim().isNotEmpty == true)
              AspectRatio(
                aspectRatio: 16 / 7,
                child: AppImageThumbnail(
                  url: imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  radius: 0,
                  icon: icon,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge,
                    style: WayFloTypography.caption.copyWith(
                      color: WfDashColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(title, style: WayFloTypography.headline),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: WayFloTypography.body.copyWith(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class FlowActionBar extends StatelessWidget {
  const FlowActionBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: ContinuousPageBackground.active(context)
          ? WayFloTokens.transparent
          : WayFloTokens.bgPrimary,
      border: ContinuousPageBackground.active(context)
          ? null
          : const Border(top: BorderSide(color: WfDashColors.cardBorder)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: child,
      ),
    ),
  );
}

/// Lightweight skeleton: no shader, ticker or image decoding while waiting on API.
class FlowListSkeleton extends StatelessWidget {
  const FlowListSkeleton({super.key, this.count = 4});
  final int count;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đang tải danh sách',
    child: ExcludeSemantics(
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: WayFloTokens.bgPrimary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    _bone(52, 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bone(double.infinity, 14),
                          const SizedBox(height: 10),
                          FractionallySizedBox(
                            widthFactor: .65,
                            child: _bone(double.infinity, 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
  Widget _bone(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: WayFloTokens.surfaceBorder,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}

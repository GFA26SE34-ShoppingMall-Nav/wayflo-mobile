import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';

/// The same calm brand treatment on sign-in, registration and recovery.
class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 24),
      Row(
        children: [
          Image.asset(
            'assets/images/wayflo_mark.png',
            width: 36,
            height: 36,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          SizedBox(width: 8),
          Text(
            'WayFlo',
            style: WayFloTypography.title1.copyWith(
              color: WfDashColors.primary,
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Text(
        title,
        style: WayFloTypography.title1.copyWith(color: WfDashColors.text),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: WayFloTypography.body.copyWith(
          color: WfDashColors.textSecondary,
        ),
      ),
      const SizedBox(height: 12),
    ],
  );
}

/// Real API images only; missing/broken images use the same quiet placeholder.
class AppImageThumbnail extends StatelessWidget {
  const AppImageThumbnail({
    super.key,
    this.url,
    this.width = 72,
    this.height = 72,
    this.icon = Icons.storefront_outlined,
    this.radius = 12,
    this.decodeWidth = 400,
    this.isLogo = false,
    this.fallbackLabel,
  });
  final String? url;
  final double width, height, radius;
  final int decodeWidth;
  final bool isLogo;
  final IconData icon;
  final String? fallbackLabel;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url?.trim() ?? '');
    final valid =
        uri != null &&
        ['http', 'https'].contains(uri.scheme) &&
        uri.host.isNotEmpty;
    final fallback = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WfDashColors.selectedBackground, WfDashColors.tint50],
        ),
      ),
      child: Center(
        child: fallbackLabel == null
            ? Icon(icon, color: WfDashColors.primary, size: 28)
            : Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  fallbackLabel!,
                  textAlign: TextAlign.center,
                  style: WayFloTypography.caption.copyWith(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: valid
            ? WayFloNetworkImage(
                uri.toString(),
                isLogo: isLogo,
                fit: BoxFit.cover,
                cacheWidth: decodeWidth,
                errorBuilder: (_, error, stack) => fallback,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : fallback,
              )
            : fallback,
      ),
    );
  }
}

class AppContextCard extends StatelessWidget {
  const AppContextCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.icon = Icons.apartment_outlined,
    this.onTap,
  });
  final String title, subtitle;
  final String? imageUrl;
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: WfDashColors.tint50,
    borderRadius: BorderRadius.circular(WfDashRadius.base),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(WfDashSpace.cardPadding),
        child: Row(
          children: [
            AppImageThumbnail(url: imageUrl, icon: icon, width: 72, height: 76),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: WayFloTypography.headline.copyWith(
                      color: WfDashColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: WayFloTypography.caption.copyWith(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: WfDashColors.primary,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class AppToolTile extends StatelessWidget {
  const AppToolTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.color = WfDashColors.primary,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
    color: WayFloTokens.bgPrimary,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(WfDashRadius.base),
      side: const BorderSide(color: WfDashColors.cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(WfDashSpace.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 26, color: color),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: WayFloTypography.caption.copyWith(
                      color: WfDashColors.text,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: WfDashColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

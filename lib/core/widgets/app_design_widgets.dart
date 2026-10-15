import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/app_ui.dart';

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
      const Row(
        children: [
          Icon(Icons.layers_outlined, color: AppColors.primary, size: 28),
          SizedBox(width: 8),
          Text(
            'WayFlo',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 28,
          height: 1.25,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          height: 1.5,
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
  });
  final String? url;
  final double width, height, radius;
  final IconData icon;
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
          colors: [AppColors.selected, AppColors.surfaceSoft],
        ),
      ),
      child: Center(child: Icon(icon, color: AppColors.primary, size: 28)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: valid
            ? Image.network(
                uri.toString(),
                fit: BoxFit.cover,
                cacheWidth: 400,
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
    color: AppColors.surfaceSoft,
    borderRadius: BorderRadius.circular(AppUi.cardRadius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary,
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
                color: AppColors.primary,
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
    this.color = AppColors.primary,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

class BuildingPreviewActions extends StatelessWidget {
  const BuildingPreviewActions({
    super.key,
    required this.on3d,
    required this.onDirections,
    this.routing = false,
  });
  final VoidCallback on3d;
  final VoidCallback? onDirections;
  final bool routing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stacked =
          box.maxWidth < 330 || MediaQuery.textScalerOf(context).scale(14) > 18;
      final directions = WayFloButton(
        label: routing ? 'Đang tìm…' : 'Chỉ đường',
        icon: Icons.near_me_outlined,
        compact: true,
        loading: routing,
        onPressed: routing ? null : onDirections,
      );
      final view3d = WayFloButton(
        label: 'Xem 3D',
        icon: Icons.view_in_ar_rounded,
        compact: true,
        tone: WayFloButtonTone.secondary,
        onPressed: on3d,
      );
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [directions, const SizedBox(height: 8), view3d],
        );
      }
      return Row(
        children: [
          Expanded(child: directions),
          const SizedBox(width: 10),
          Expanded(child: view3d),
        ],
      );
    },
  );
}

/// Height budget shared by the persistent sheet and the map's location button.
double buildingPreviewRestingHeight(BuildContext context) =>
    (MediaQuery.sizeOf(context).width < 362 ? 258 : 196) +
    (MediaQuery.textScalerOf(context).scale(14) / 14 - 1) * 300;

/// Compact building identity. Details expand the sheet; websites stay in contacts.
class MapBuildingPreview extends StatelessWidget {
  const MapBuildingPreview({
    super.key,
    required this.name,
    required this.address,
    required this.on3d,
    required this.onDirections,
    required this.saved,
    required this.onSaved,
    this.imageUrl,
    this.routing = false,
    this.hours,
    this.distance,
    this.onDetails,
    this.onClose,
    this.onPhotos,
    this.expanded = false,
  });
  final String name, address;
  final String? imageUrl, hours, distance;
  final VoidCallback on3d;
  final VoidCallback? onDirections, onSaved, onDetails, onClose, onPhotos;
  final bool saved, routing, expanded;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onPhotos,
            child: ClipRRect(
              borderRadius: WayFloTokens.radiusCard,
              child: SizedBox(
                width: 104,
                height: 88,
                child: imageUrl?.trim().isNotEmpty != true
                    ? _fallback()
                    : Image.network(
                        imageUrl!,
                        fit: BoxFit.cover,
                        cacheWidth: 216,
                        errorBuilder: (_, _, _) => _fallback(),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: expanded
                      ? 'Thu gọn thông tin tòa nhà'
                      : 'Xem chi tiết tòa nhà',
                  child: InkWell(
                    onTap: onDetails,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (hours != null || distance != null) ...[
                  const SizedBox(height: WayFloTokens.space8),
                  Wrap(
                    spacing: WayFloTokens.space8,
                    runSpacing: WayFloTokens.space4,
                    children: [
                      if (hours != null)
                        WayFloStatusBadge(
                          label: hours!,
                          tone: WayFloStatusTone.neutral,
                          icon: Icons.schedule_rounded,
                        ),
                      if (distance != null)
                        WayFloStatusBadge(
                          label: distance!,
                          tone: WayFloStatusTone.info,
                          icon: Icons.near_me_outlined,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
            onPressed: onSaved,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Icon(
              saved ? Icons.favorite : Icons.favorite_border,
              color: saved
                  ? WayFloTokens.brandBlue
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              size: 24,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      BuildingPreviewActions(
        on3d: on3d,
        onDirections: onDirections,
        routing: routing,
      ),
    ],
  );

  Widget _fallback() => const ColoredBox(
    color: WayFloTokens.bgTint,
    child: Center(
      child: Icon(
        Icons.apartment_outlined,
        color: WayFloTokens.brandBlue,
        size: 30,
      ),
    ),
  );
}

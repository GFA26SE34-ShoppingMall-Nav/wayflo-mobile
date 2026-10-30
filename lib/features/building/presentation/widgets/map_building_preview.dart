import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

class BuildingPrimaryActions extends StatelessWidget {
  const BuildingPrimaryActions({
    super.key,
    required this.onExplore,
    required this.onDirections,
    this.routing = false,
  });
  final VoidCallback onExplore;
  final VoidCallback? onDirections;
  final bool routing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stacked =
          box.maxWidth < 330 || MediaQuery.textScalerOf(context).scale(14) > 18;
      final explore = FilledButton(
        onPressed: onExplore,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.layers_outlined, size: 20),
            SizedBox(width: 8),
            Flexible(
              child: Text('Khám phá tòa nhà', textAlign: TextAlign.center),
            ),
          ],
        ),
      );
      final directions = Tooltip(
        message: 'Chỉ đường',
        child: TextButton(
          onPressed: routing ? null : onDirections,
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            backgroundColor: const Color(0xFFEDF4FF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (routing)
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: WayFloTokens.bgSecondary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                )
              else
                const Icon(Icons.near_me_outlined, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  routing ? 'Đang tìm…' : 'Đến đây',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      );
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [explore, const SizedBox(height: 8), directions],
        );
      }
      return Row(
        children: [
          Expanded(flex: 3, child: explore),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: directions),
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
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 112,
                height: 82,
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
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const MapText.caption(color: Color(0xFF526481)),
                ),
                if (distance != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    distance!,
                    style: const MapText.caption(color: Color(0xFF526481)),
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
              color: saved ? WfDashColors.primary : const Color(0xFF6F819D),
              size: 24,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      BuildingPrimaryActions(
        onExplore: on3d,
        onDirections: onDirections,
        routing: routing,
      ),
    ],
  );

  Widget _fallback() => const ColoredBox(
    color: Color(0xFFEAF3FF),
    child: Center(
      child: Icon(Icons.apartment_outlined, color: Color(0xFF1664FF), size: 30),
    ),
  );
}

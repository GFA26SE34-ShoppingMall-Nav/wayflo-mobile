import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';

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
            borderRadius: BorderRadius.circular(12),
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
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (routing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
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
    (MediaQuery.sizeOf(context).width < 362 ? 350 : 310) +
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
          Tooltip(
            message: 'Xem ảnh tòa nhà',
            child: InkWell(
              onTap: onPhotos,
              borderRadius: BorderRadius.circular(8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 60,
                  height: 60,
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
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const MapText.cardTitle(),
                ),
                Tooltip(
                  message: expanded
                      ? 'Thu gọn thông tin tòa nhà'
                      : 'Xem chi tiết tòa nhà',
                  child: TextButton(
                    onPressed: onDetails,
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      foregroundColor: const Color(0xFF526481),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            expanded ? 'Thu gọn' : 'Thông tin chi tiết',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          expanded
                              ? Icons.expand_less_rounded
                              : Icons.chevron_right_rounded,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
            onPressed: onSaved,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            style: IconButton.styleFrom(
              foregroundColor: saved
                  ? const Color(0xFF1460FF)
                  : const Color(0xFF526481),
            ),
            icon: Icon(
              saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 23,
            ),
          ),
          if (onClose != null)
            IconButton(
              tooltip: 'Đóng tòa nhà',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded, size: 22),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.location_on_outlined,
              size: 18,
              color: Color(0xFF526481),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              address,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const MapText.caption(color: Color(0xFF526481)),
            ),
          ),
        ],
      ),
      if (hours != null || distance != null) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 18,
          runSpacing: 8,
          children: [
            if (hours != null) _meta(Icons.schedule_outlined, hours!),
            if (distance != null) _meta(Icons.near_me_outlined, distance!),
          ],
        ),
      ],
      const SizedBox(height: 16),
      BuildingPrimaryActions(
        onExplore: on3d,
        onDirections: onDirections,
        routing: routing,
      ),
    ],
  );

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: const Color(0xFF526481)),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const MapText.caption(color: Color(0xFF526481)),
        ),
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

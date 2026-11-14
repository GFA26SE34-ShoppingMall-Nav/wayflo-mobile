import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_favorite_icon.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

/// The same secondary map action on the preview card and detail sheet.
class BuildingView3DButton extends StatelessWidget {
  const BuildingView3DButton({
    super.key,
    this.buttonKey,
    required this.onPressed,
  });

  final Key? buttonKey;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      // The shared FilledButton backgroundBuilder paints a primary gradient
      // over explicit secondary colors. This action uses its own flat fill.
      filledButtonTheme: const FilledButtonThemeData(),
      colorScheme: Theme.of(context).colorScheme.copyWith(
        primary: WayFloTokens.brandBlue,
        surface: WayFloTokens.selectedFill,
        outlineVariant: WayFloTokens.transparent,
      ),
    ),
    child: WayFloButton(
      key: buttonKey,
      label: 'Xem 3D',
      icon: Icons.layers_outlined,
      compact: true,
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusControl,
      ),
      tone: WayFloButtonTone.secondary,
      onPressed: onPressed,
    ),
  );
}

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
          box.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 18;
      final directions = WayFloButton(
        key: const ValueKey('building-action-directions'),
        label: routing ? 'Đang tìm…' : 'Chỉ đường',
        icon: Icons.near_me_outlined,
        compact: true,
        loading: routing,
        onPressed: routing ? null : onDirections,
      );
      final view3d = BuildingView3DButton(
        buttonKey: const ValueKey('building-action-3d'),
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
    (MediaQuery.sizeOf(context).width < 350 ? 336 : 230) +
    (MediaQuery.textScalerOf(context).scale(14) / 14 - 1) * 180;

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
    this.isOpen,
    this.distance,
    this.onDetails,
    this.onPhotos,
    this.expanded = false,
    this.rank,
    this.rankSelected = false,
  });
  final String name, address;
  final bool? isOpen;
  final String? imageUrl, hours, distance;
  final VoidCallback on3d;
  final VoidCallback? onDirections, onSaved, onDetails, onPhotos;
  final bool? saved;
  final bool routing, expanded, rankSelected;
  final int? rank;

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
            borderRadius: WayFloTokens.radiusCard,
            child: ClipRRect(
              borderRadius: WayFloTokens.radiusCard,
              child: SizedBox.square(
                key: const ValueKey('building-preview-image'),
                dimension: 76,
                child: imageUrl?.trim().isNotEmpty == true
                    ? Image.network(
                        imageUrl!,
                        fit: BoxFit.cover,
                        cacheWidth: 240,
                        errorBuilder: (_, _, _) => _imageFallback(),
                      )
                    : _imageFallback(),
              ),
            ),
          ),
          const SizedBox(width: WayFloTokens.space12),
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
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (rank case final number?) ...[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: rankSelected
                                  ? WayFloTokens.brandBlue
                                  : WayFloTokens.selectedFill,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(
                                WayFloTokens.space4,
                              ),
                              child: Text(
                                '$number',
                                style: WayFloTypography.caption.copyWith(
                                  color: rankSelected
                                      ? WayFloTokens.textInverse
                                      : WayFloTokens.brandBlue,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: WayFloTokens.space4),
                        ],
                        Expanded(
                          child: Text(name, style: WayFloTypography.headline),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: WayFloTokens.space4),
                Text(
                  address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.caption,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: saved == true ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
            onPressed: onSaved,
            constraints: const BoxConstraints(
              minWidth: WayFloTokens.minimumTouchTarget,
              minHeight: WayFloTokens.minimumTouchTarget,
            ),
            icon: WayFloFavoriteIcon(
              saved: saved,
              color: WayFloTokens.textSecondary,
            ),
          ),
        ],
      ),
      if (isOpen != null || hours != null || distance != null) ...[
        const SizedBox(height: WayFloTokens.space8),
        Wrap(
          spacing: WayFloTokens.space8,
          runSpacing: WayFloTokens.space4,
          children: [
            if (isOpen != null)
              WayFloStatusBadge(
                label: isOpen! ? 'Đang mở' : 'Đã đóng',
                tone: isOpen!
                    ? WayFloStatusTone.success
                    : WayFloStatusTone.neutral,
                icon: Icons.circle,
              ),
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
      const SizedBox(height: 14),
      BuildingPreviewActions(
        on3d: on3d,
        onDirections: onDirections,
        routing: routing,
      ),
    ],
  );

  Widget _imageFallback() => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [WayFloTokens.successFill, WayFloTokens.bgTint],
      ),
    ),
    child: Center(
      child: Icon(
        Icons.apartment_rounded,
        size: 40,
        color: WayFloTokens.brandBlue,
      ),
    ),
  );
}

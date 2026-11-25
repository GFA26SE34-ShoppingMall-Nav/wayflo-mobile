import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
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
    this.onShare,
    this.routing = false,
  });
  final VoidCallback on3d;
  final VoidCallback? onDirections, onShare;
  final bool routing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stacked =
          box.maxWidth < (onShare == null ? 280 : 320) ||
          MediaQuery.textScalerOf(context).scale(14) > 18;
      final directions = _PreviewRaisedSurface(
        child: WayFloButton(
          key: const ValueKey('building-action-directions'),
          label: routing ? 'Đang tìm…' : 'Chỉ đường',
          icon: Icons.near_me_outlined,
          compact: true,
          loading: routing,
          onPressed: routing ? null : onDirections,
        ),
      );
      final view3d = _PreviewRaisedSurface(
        child: BuildingView3DButton(
          buttonKey: const ValueKey('building-action-3d'),
          onPressed: on3d,
        ),
      );
      final share = onShare == null
          ? null
          : _PreviewRaisedSurface(
              child: IconButton.filledTonal(
                key: const ValueKey('building-action-share'),
                tooltip: 'Chia sẻ tòa nhà',
                onPressed: onShare,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(WayFloTokens.controlHeight),
                  backgroundColor: WayFloTokens.selectedFill,
                  foregroundColor: WayFloTokens.brandBlue,
                  shape: const RoundedRectangleBorder(
                    borderRadius: WayFloTokens.radiusControl,
                  ),
                ),
                icon: const Icon(Icons.ios_share_outlined, size: 20),
              ),
            );
      final secondaryActions = Row(
        children: [
          Expanded(child: view3d),
          if (share != null) ...[const SizedBox(width: 8), share],
        ],
      );
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [directions, const SizedBox(height: 8), secondaryActions],
        );
      }
      return Row(
        children: [
          Expanded(child: directions),
          const SizedBox(width: 10),
          Expanded(child: view3d),
          if (share != null) ...[const SizedBox(width: 8), share],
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
    this.onShare,
    this.expanded = false,
    this.rank,
    this.rankSelected = false,
  });
  final String name, address;
  final bool? isOpen;
  final String? imageUrl, hours, distance;
  final VoidCallback on3d;
  final VoidCallback? onDirections, onSaved, onDetails, onPhotos, onShare;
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
                    ? WayFloNetworkImage(
                        imageUrl!,
                        fit: BoxFit.contain,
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
              _PreviewRaisedSurface(
                child: WayFloStatusBadge(
                  label: isOpen! ? 'Đang mở' : 'Đã đóng',
                  tone: isOpen!
                      ? WayFloStatusTone.success
                      : WayFloStatusTone.neutral,
                  icon: Icons.circle,
                ),
              ),
            if (hours != null)
              _PreviewRaisedSurface(
                child: WayFloStatusBadge(
                  label: hours!,
                  tone: WayFloStatusTone.neutral,
                  icon: Icons.schedule_rounded,
                ),
              ),
            if (distance != null)
              _PreviewRaisedSurface(
                child: WayFloStatusBadge(
                  label: distance!,
                  tone: WayFloStatusTone.info,
                  icon: Icons.near_me_outlined,
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 14),
      BuildingPreviewActions(
        on3d: on3d,
        onShare: onShare,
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

/// Keeps the summary controls distinct from the illustrated page background.
class _PreviewRaisedSurface extends StatelessWidget {
  const _PreviewRaisedSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      borderRadius: WayFloTokens.radiusControl,
      boxShadow: WayFloTokens.shadowControl,
    ),
    child: child,
  );
}

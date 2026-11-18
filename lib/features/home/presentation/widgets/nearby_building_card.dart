import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_favorite_icon.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';

/// A direct entry to building details; saving remains a separate action.
class NearbyBuildingCard extends StatelessWidget {
  const NearbyBuildingCard({
    super.key,
    required this.building,
    required this.onTap,
    required this.saved,
    required this.onSaved,
    this.distance,
    this.selected = false,
  });
  final BuildingModel building;
  final VoidCallback onTap;
  final VoidCallback? onSaved;
  final bool? saved;
  final String? distance;
  final bool selected;

  @override
  Widget build(BuildContext context) => Material(
    color: WayFloTokens.bgPrimary,
    shape: RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusCard,
      side: BorderSide(
        color: selected ? WayFloTokens.selectedFill : WayFloTokens.borderSubtle,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: WayFloTokens.radiusControl,
                child: SizedBox.square(
                  dimension: 64,
                  child: building.logoUrl?.trim().isNotEmpty == true
                      ? WayFloNetworkImage(
                          building.logoUrl!,
                          fit: BoxFit.contain,
                          cacheWidth: 192,
                          errorBuilder: (_, _, _) => _fallback(),
                        )
                      : _fallback(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    building.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: WayFloTypography.headline,
                  ),
                  if (building.address.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      building.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WayFloTypography.caption.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                  ],
                  if (distance != null ||
                      (building.openingTime != null &&
                          building.closingTime != null)) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (building.openingTime != null &&
                            building.closingTime != null)
                          Text(
                            '${building.openingTime!.split(':').take(2).join(':')} – ${building.closingTime!.split(':').take(2).join(':')}',
                            style: WayFloTypography.caption.copyWith(
                              color: WayFloTokens.textSecondary,
                            ),
                          ),
                        if (distance != null)
                          Text(
                            distance!,
                            style: WayFloTypography.caption.copyWith(
                              color: WayFloTokens.brandBlue,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            Column(
              children: [
                IconButton(
                  tooltip: saved == true ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
                  onPressed: onSaved,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: WayFloFavoriteIcon(
                    saved: saved,
                    color: WayFloTokens.textSecondary,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: WayFloTokens.textMuted,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _fallback() => const ColoredBox(
    color: WayFloTokens.selectedFill,
    child: Icon(
      Icons.apartment_rounded,
      color: WayFloTokens.brandBlue,
      size: 28,
    ),
  );
}

import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/promotions/presentation/poi_promotions_section.dart';

/// Supplementary data never blocks search or changes its ordering.
class SearchPoiResult extends StatelessWidget {
  const SearchPoiResult({
    super.key,
    required this.poi,
    required this.promotions,
    required this.photo,
    required this.onTap,
  });
  final VisitorPoi poi;
  final Future<List<StorePromotion>> promotions;
  final Future<String?> photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<StorePromotion>>(
    future: promotions,
    builder: (context, offers) {
      final promotion = offers.data
          ?.where(
            (p) =>
                p.poiId == poi.id &&
                p.buildingId == poi.buildingId &&
                p.phase == 'ONGOING' &&
                p.title.trim().isNotEmpty &&
                (p.endTime == null || p.endTime!.isAfter(DateTime.now())),
          )
          .firstOrNull;
      return FutureBuilder<String?>(
        future: photo,
        builder: (context, image) => _card(context, image.data, promotion),
      );
    },
  );

  Widget _card(
    BuildContext context,
    String? image,
    StorePromotion? promotion,
  ) => Column(
    children: [
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          child: LayoutBuilder(
            builder: (context, box) {
              final compact =
                  box.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24;
              final photoSize = compact ? 64.0 : 82.0;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AppImageThumbnail(
                    url:
                        poi.metadata.images
                            .where((s) => s.trim().isNotEmpty)
                            .firstOrNull ??
                        image,
                    width: photoSize,
                    height: photoSize,
                    radius: 12,
                    decodeWidth: 288,
                    fallbackLabel: 'Chưa có ảnh',
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          poi.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: WayFloTypography.cardTitleSize,
                            fontWeight: WayFloTypography.extraBold,
                            color: WayFloTokens.ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        if (poi.buildingName?.trim().isNotEmpty == true)
                          _location(
                            Icons.apartment_outlined,
                            poi.buildingName!,
                          ),
                        if (poi.floorName?.trim().isNotEmpty == true) ...[
                          const SizedBox(height: 4),
                          _location(Icons.location_on_outlined, poi.floorName!),
                        ],
                        if (poi.buildingName?.trim().isNotEmpty != true &&
                            poi.floorName?.trim().isNotEmpty != true)
                          _location(
                            Icons.location_on_outlined,
                            'Chưa cập nhật vị trí',
                          ),
                        if (promotion != null) ...[
                          const SizedBox(height: 7),
                          Material(
                            color: WayFloTokens.bgTint,
                            borderRadius: BorderRadius.circular(22),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PromotionDetailsPage(
                                    promotion: promotion,
                                    poiName: poi.name,
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.local_offer_outlined,
                                      color: WayFloTokens.actionBlue,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        promotion.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: WayFloTokens.actionBlue,
                                          fontWeight: WayFloTypography.semibold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: WayFloTokens.textMuted,
                  ),
                ],
              );
            },
          ),
        ),
      ),
      const Divider(height: 1, color: WayFloTokens.selectedFill),
    ],
  );
  Widget _location(IconData icon, String label) => Builder(
    builder: (context) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            icon,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

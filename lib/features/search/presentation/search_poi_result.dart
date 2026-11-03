import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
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
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusCard,
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: LayoutBuilder(
                builder: (context, box) {
                  final compact =
                      box.maxWidth < 285 ||
                      MediaQuery.textScalerOf(context).scale(16) > 24;
                  final photoSize = compact ? 48.0 : 64.0;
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
                        radius: 10,
                        decodeWidth: 288,
                        fallbackLabel: 'Chưa có ảnh',
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              poi.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            if (poi.buildingName?.trim().isNotEmpty == true)
                              _location(
                                Icons.apartment_outlined,
                                poi.buildingName!,
                              ),
                            if (poi.floorName?.trim().isNotEmpty == true) ...[
                              const SizedBox(height: 5),
                              _location(
                                Icons.location_on_outlined,
                                poi.floorName!,
                              ),
                            ],
                            if (poi.buildingName?.trim().isNotEmpty != true &&
                                poi.floorName?.trim().isNotEmpty != true)
                              _location(
                                Icons.location_on_outlined,
                                'Chưa cập nhật vị trí',
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          if (promotion != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Material(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: WayFloTokens.radiusControl,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PromotionDetailsPage(
                          promotion: promotion,
                          poiName: poi.name,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.local_offer_outlined,
                          color: Theme.of(context).colorScheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            promotion.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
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

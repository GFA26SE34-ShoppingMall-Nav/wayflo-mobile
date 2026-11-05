import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_content_shelf.dart';
import '../data/promotion_source.dart';
import 'poi_promotions_section.dart';

class BuildingPromotionsSection extends StatefulWidget {
  const BuildingPromotionsSection({
    super.key,
    required this.buildingId,
    required this.buildingName,
    this.loader,
    this.onLoadSettled,
  });
  final String buildingId, buildingName;
  final Future<List<StorePromotion>> Function(String)? loader;
  final VoidCallback? onLoadSettled;
  @override
  State<BuildingPromotionsSection> createState() =>
      _BuildingPromotionsSectionState();
}

class _BuildingPromotionsSectionState extends State<BuildingPromotionsSection> {
  late Future<List<StorePromotion>> _feed = _load();
  Future<List<StorePromotion>> _load() async {
    try {
      return await (widget.loader?.call(widget.buildingId) ??
          ApiPromotionSource(
            AppDependencies.dioClient.dio,
          ).forBuilding(widget.buildingId));
    } finally {
      widget.onLoadSettled?.call();
    }
  }

  @override
  void didUpdateWidget(covariant BuildingPromotionsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buildingId != widget.buildingId ||
        oldWidget.loader != widget.loader) {
      _feed = _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<StorePromotion>>(
    future: _feed,
    builder: (context, snapshot) {
      if (snapshot.hasData && snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final items = snapshot.data ?? const <StorePromotion>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BuildingShelfHeader(
            title: 'Ưu đãi trong trung tâm',
            onViewAll: items.isEmpty
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PromotionListPage(
                        items: items,
                        poiName: widget.buildingName,
                        buildingMode: true,
                      ),
                    ),
                  ),
          ),
          if (snapshot.hasError) ...[
            const Text(
              'Chưa tải được ưu đãi trong tòa nhà.',
              style: TextStyle(color: WfDashColors.textSecondary),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() {
                  _feed = _load();
                }),
                child: const Text('Thử lại ưu đãi'),
              ),
            ),
          ] else if (!snapshot.hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(child: _OfferSkeleton()),
                  SizedBox(width: 12),
                  Expanded(child: _OfferSkeleton()),
                ],
              ),
            )
          else ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, box) {
                return SizedBox(
                  height: BuildingContentShelf.height(context),
                  child: ListView.separated(
                    key: const ValueKey('building-promotions'),
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length > 5 ? 5 : items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: BuildingContentShelf.gap),
                    itemBuilder: (context, index) => SizedBox(
                      width: BuildingContentShelf.cardWidth(box.maxWidth),
                      child: _PromotionCard(promotion: items[index]),
                    ),
                  ),
                );
              },
            ),
          ],
          const Divider(height: 32),
        ],
      );
    },
  );
}

class _PromotionCard extends StatelessWidget {
  const _PromotionCard({required this.promotion});
  final StorePromotion promotion;
  @override
  Widget build(BuildContext context) => BuildingShelfCard(
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PromotionDetailsPage(
          promotion: promotion,
          poiName: promotion.poiName,
        ),
      ),
    ),
    media: Stack(
      fit: StackFit.expand,
      children: [
        AppImageThumbnail(
          url: promotion.bannerUrl,
          width: double.infinity,
          height: BuildingContentShelf.mediaHeight,
          radius: 0,
          icon: Icons.local_offer_outlined,
        ),
        Positioned(
          top: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: WfDashColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Ưu đãi',
              style: TextStyle(
                color: WayFloTokens.bgPrimary,
                fontSize: WayFloTypography.captionSize,
                fontWeight: WayFloTypography.semibold,
              ),
            ),
          ),
        ),
      ],
    ),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          promotion.poiName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: WayFloTypography.footnoteSize,
            height: 1.3,
            color: WfDashColors.textSecondary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          promotion.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: WayFloTypography.subheadlineSize,
            height: 1.3,
            fontWeight: WayFloTypography.bold,
          ),
        ),
        const Spacer(),
        Text(
          promotion.phaseLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: WayFloTypography.footnoteSize,
            height: 1.3,
            color: WfDashColors.primary,
          ),
        ),
        if (promotion.dates.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            promotion.dates,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: WayFloTypography.captionSize,
              height: 1.3,
              color: WfDashColors.textSecondary,
            ),
          ),
        ],
      ],
    ),
  );
}

class _OfferSkeleton extends StatelessWidget {
  const _OfferSkeleton();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 110,
          decoration: BoxDecoration(
            color: WayFloTokens.bgSecondary,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(height: 10),
        Container(height: 14, color: WayFloTokens.bgSecondary),
        const SizedBox(height: 8),
        Container(height: 12, width: 100, color: WayFloTokens.bgSecondary),
      ],
    ),
  );
}

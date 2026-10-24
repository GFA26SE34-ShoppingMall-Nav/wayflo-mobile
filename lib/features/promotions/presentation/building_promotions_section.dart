import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import '../data/promotion_source.dart';
import 'poi_promotions_section.dart';

class BuildingPromotionsSection extends StatefulWidget {
  const BuildingPromotionsSection({
    super.key,
    required this.buildingId,
    required this.buildingName,
    this.loader,
  });
  final String buildingId, buildingName;
  final Future<List<StorePromotion>> Function(String)? loader;
  @override
  State<BuildingPromotionsSection> createState() =>
      _BuildingPromotionsSectionState();
}

class _BuildingPromotionsSectionState extends State<BuildingPromotionsSection> {
  late Future<List<StorePromotion>> _feed = _load();
  Future<List<StorePromotion>> _load() =>
      widget.loader?.call(widget.buildingId) ??
      ApiPromotionSource(
        AppDependencies.dioClient.dio,
      ).forBuilding(widget.buildingId);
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Ưu đãi trong tòa nhà',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              if (items.isNotEmpty)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PromotionListPage(
                        items: items,
                        poiName: widget.buildingName,
                        buildingMode: true,
                      ),
                    ),
                  ),
                  child: const Text('Xem tất cả'),
                ),
            ],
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
              padding: EdgeInsets.all(12),
              child: Text(
                'Đang tải ưu đãi…',
                style: TextStyle(color: WfDashColors.textSecondary),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, box) {
                final scaler = MediaQuery.textScalerOf(context);
                return SizedBox(
                  height:
                      130 +
                      48 +
                      scaler.scale(13) * 4.5 +
                      scaler.scale(15) * 2.6,
                  child: ListView.separated(
                    key: const ValueKey('building-promotions'),
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length > 5 ? 5 : items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => SizedBox(
                      width: (box.maxWidth * .76).clamp(220, 320),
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
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Color(0xFFDCE7F8)),
    ),
    child: InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PromotionDetailsPage(
            promotion: promotion,
            poiName: promotion.poiName,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 130,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImageThumbnail(
                  url: promotion.bannerUrl,
                  width: double.infinity,
                  height: 130,
                  radius: 0,
                  icon: Icons.local_offer_outlined,
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WfDashColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Ưu đãi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promotion.poiName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: WfDashColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  promotion.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  promotion.phaseLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: WfDashColors.primary,
                  ),
                ),
                if (promotion.dates.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    promotion.dates,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

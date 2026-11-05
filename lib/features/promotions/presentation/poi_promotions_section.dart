import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import '../data/promotion_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_editorial_ui.dart';

class PoiPromotionsSection extends StatefulWidget {
  const PoiPromotionsSection({
    super.key,
    required this.buildingId,
    required this.poiId,
    required this.poiName,
    this.source,
  });
  final String buildingId, poiId, poiName;
  final PromotionSource? source;
  @override
  State<PoiPromotionsSection> createState() => _PoiPromotionsSectionState();
}

class _PoiPromotionsSectionState extends State<PoiPromotionsSection> {
  late Future<List<StorePromotion>> _feed = _load();
  Future<List<StorePromotion>> _load() =>
      (widget.source ?? ApiPromotionSource(AppDependencies.dioClient.dio))
          .forPoi(widget.buildingId, widget.poiId);
  @override
  void didUpdateWidget(covariant PoiPromotionsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buildingId != widget.buildingId ||
        oldWidget.poiId != widget.poiId ||
        oldWidget.source != widget.source) {
      _feed = _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<StorePromotion>>(
    future: _feed,
    builder: (context, snapshot) {
      final items = snapshot.data ?? const <StorePromotion>[];
      if (snapshot.hasData && items.isEmpty) {
        return const PlaceDetailEmptySection(
          icon: Icons.local_offer_outlined,
          title: 'Ưu đãi tại địa điểm',
          message: 'Chưa có ưu đãi',
        );
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Ưu đãi tại địa điểm',
                  style: TextStyle(
                    fontSize: WayFloTypography.title3Size,
                    fontWeight: WayFloTypography.extraBold,
                    color: WayFloTokens.ink,
                  ),
                ),
                if (items.length > 2)
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PromotionListPage(
                          items: items,
                          poiName: widget.poiName,
                        ),
                      ),
                    ),
                    child: const Text('Xem tất cả'),
                  ),
              ],
            ),
            if (snapshot.hasData && items.isEmpty) ...[
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    color: WayFloTokens.actionBlue,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Chưa có ưu đãi',
                    style: TextStyle(color: WfDashColors.textSecondary),
                  ),
                ],
              ),
            ] else if (snapshot.hasData) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 168,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => SizedBox(
                    width: 172,
                    child: _PromotionTile(
                      promotion: items[index],
                      poiName: widget.poiName,
                    ),
                  ),
                ),
              ),
            ] else if (snapshot.hasError) ...[
              const Text(
                'Chưa tải được ưu đãi.',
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
            ] else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      );
    },
  );
}

class _PromotionTile extends StatelessWidget {
  const _PromotionTile({required this.promotion, required this.poiName});
  final StorePromotion promotion;
  final String poiName;
  @override
  Widget build(BuildContext context) => Material(
    color: WayFloTokens.surfaceBorder,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PromotionDetailsPage(promotion: promotion, poiName: poiName),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (promotion.bannerUrl?.isNotEmpty == true)
            Image.network(
              promotion.bannerUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(Icons.local_offer_outlined, size: 42),
              ),
            )
          else
            const Center(child: Icon(Icons.local_offer_outlined, size: 42)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [WayFloTokens.transparent, WayFloTokens.mediaScrim],
                stops: [.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 9,
            left: 9,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: WayFloTokens.bgPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '♙ Ưu đãi',
                style: TextStyle(
                  color: WayFloTokens.actionBlue,
                  fontSize: WayFloTypography.smallLabelSize,
                  fontWeight: WayFloTypography.bold,
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 10,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  promotion.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WayFloTokens.bgPrimary,
                    fontSize: WayFloTypography.subheadlineSize,
                    fontWeight: WayFloTypography.extraBold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      color: WayFloTokens.bgPrimary,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    const Flexible(
                      child: Text(
                        'Xem chi tiết',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: WayFloTokens.bgPrimary,
                          fontSize: WayFloTypography.captionSize,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class PromotionListPage extends StatelessWidget {
  const PromotionListPage({
    super.key,
    required this.items,
    required this.poiName,
    this.buildingMode = false,
  });
  final bool buildingMode;
  final List<StorePromotion> items;
  final String poiName;
  @override
  Widget build(BuildContext context) => BuildingSkyBackground(
    child: DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: WayFloTokens.transparent,
      appBar: AppBar(
        title: Text(
          buildingMode ? 'Ưu đãi trong trung tâm' : 'Ưu đãi tại cửa hàng',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            poiName,
            style: const TextStyle(
              fontSize: WayFloTypography.cardTitleSize,
              fontWeight: WayFloTypography.bold,
            ),
          ),
          const SizedBox(height: 16),
          for (final p in items)
            VisitorEditorialCard(
              title: p.title,
              eyebrow: buildingMode ? p.poiName : poiName,
              imageUrl: p.bannerUrl,
              schedule: p.dates,
              location: buildingMode ? null : p.buildingName,
              badge: p.phaseLabel,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => PromotionDetailsPage(
                    promotion: p,
                    poiName: buildingMode ? p.poiName : poiName,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class PromotionDetailsPage extends StatelessWidget {
  const PromotionDetailsPage({
    super.key,
    required this.promotion,
    required this.poiName,
  });
  final StorePromotion promotion;
  final String poiName;
  @override
  Widget build(BuildContext context) => OfferDetailPage(
    offer: VisitorOffer(
      id: promotion.id,
      title: promotion.title,
      description: promotion.description,
      merchantName: poiName,
      buildingName: promotion.buildingName,
      terms: '',
      validityLabel: promotion.dates,
      bannerUrl: promotion.bannerUrl,
      buildingId: promotion.buildingId,
      poiId: promotion.poiId,
      startTime: promotion.startTime,
      endTime: promotion.endTime,
      isOngoing: promotion.phase == 'ONGOING',
    ),
  );
}

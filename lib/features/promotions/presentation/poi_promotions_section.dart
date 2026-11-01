import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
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
      if (snapshot.hasData && snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final items = snapshot.data ?? const <StorePromotion>[];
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
                  'Ưu đãi tại cửa hàng',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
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
            if (snapshot.hasData) ...[
              Text(
                '${items.length} ưu đãi',
                style: const TextStyle(
                  color: WfDashColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              for (final p in items.take(2))
                _PromotionTile(promotion: p, poiName: widget.poiName),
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDCE7F8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                PromotionDetailsPage(promotion: promotion, poiName: poiName),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImageThumbnail(
                url: promotion.bannerUrl,
                width: 80,
                height: 80,
                radius: 8,
                icon: Icons.local_offer_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      poiName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '●  ${promotion.phaseLabel}',
                      style: TextStyle(
                        color: promotion.phase == 'ONGOING'
                            ? WfDashColors.primary
                            : WfDashColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (promotion.dates.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        promotion.dates,
                        style: const TextStyle(
                          fontSize: 12,
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: WfDashColors.textSecondary,
              ),
            ],
          ),
        ),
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
      backgroundColor: Colors.transparent,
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
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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

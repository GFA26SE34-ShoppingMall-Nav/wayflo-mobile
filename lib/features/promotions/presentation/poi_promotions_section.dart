import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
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
    this.initialFeed,
  });
  final String buildingId, poiId, poiName;
  final PromotionSource? source;
  final Future<List<StorePromotion>>? initialFeed;
  @override
  State<PoiPromotionsSection> createState() => _PoiPromotionsSectionState();
}

class _PoiPromotionsSectionState extends State<PoiPromotionsSection> {
  late Future<List<StorePromotion>> _feed = widget.initialFeed ?? _load();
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
                  style: WayFloTypography.headline,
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
              for (final item in items.take(2))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PromotionTile(
                    promotion: item,
                    poiName: widget.poiName,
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
                padding: EdgeInsets.only(top: 10),
                child: WayFloSkeleton(
                  height: 100,
                  borderRadius: WayFloTokens.radiusCard,
                ),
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final mediaWidth = (bounds.maxWidth * .33).clamp(56.0, 124.0);
      final seam = mediaWidth + 24;
      return PhysicalShape(
        clipper: _TicketOutline(seam),
        elevation: 6,
        shadowColor: WayFloTokens.shadowFloating,
        color: WayFloTokens.bgPrimary,
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: WayFloTokens.transparent,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PromotionDetailsPage(
                  promotion: promotion,
                  poiName: poiName,
                ),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 10,
                  bottom: 10,
                  left: seam,
                  child: const CustomPaint(
                    size: Size(1, 0),
                    painter: _TicketSeam(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      AppImageThumbnail(
                        url: promotion.bannerUrl,
                        width: mediaWidth,
                        height: mediaWidth,
                        icon: Icons.local_offer_outlined,
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.local_offer_outlined,
                                    size: 16,
                                    color: WayFloTokens.brandBlue,
                                  ),
                                  SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Ưu đãi',
                                      style: WayFloTypography.caption,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                promotion.title,
                                style: WayFloTypography.headline,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Xem chi tiết',
                                      style: WayFloTypography.subheadline
                                          .copyWith(
                                            color: WayFloTokens.brandBlue,
                                          ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: WayFloTokens.brandBlue,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _TicketOutline extends CustomClipper<Path> {
  const _TicketOutline(this.seam);
  final double seam;

  @override
  Path getClip(Size size) {
    final outline = Path()
      ..addRRect(WayFloTokens.radiusCard.toRRect(Offset.zero & size));
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(seam, 0), radius: 8))
      ..addOval(Rect.fromCircle(center: Offset(seam, size.height), radius: 8));
    return Path.combine(PathOperation.difference, outline, notches);
  }

  @override
  bool shouldReclip(_TicketOutline oldClipper) => oldClipper.seam != seam;
}

class _TicketSeam extends CustomPainter {
  const _TicketSeam();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = WayFloTokens.textTertiary;
    for (var y = 0.0; y + 4 <= size.height; y += 8) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 4), paint);
    }
  }

  @override
  bool shouldRepaint(_TicketSeam oldDelegate) => false;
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
        leading: Navigator.canPop(context) ? const AppBackButton() : null,
        title: Text(
          buildingMode ? 'Ưu đãi trong trung tâm' : 'Ưu đãi tại cửa hàng',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(poiName, style: WayFloTypography.headline),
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
      imageUrls: promotion.imageUrls,
      buildingId: promotion.buildingId,
      poiId: promotion.poiId,
      startTime: promotion.startTime,
      endTime: promotion.endTime,
      isOngoing: promotion.phase == 'ONGOING',
    ),
  );
}

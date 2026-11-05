import 'dart:async';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import '../data/visitor_offer.dart';
import 'visitor_offer_poi_page.dart';
import 'visitor_event_building_page.dart';

class OfferDetailPage extends StatefulWidget {
  const OfferDetailPage({super.key, required this.offer, this.onOpenBuilding});
  final VisitorOffer offer;
  final VoidCallback? onOpenBuilding;
  @override
  State<OfferDetailPage> createState() => _OfferDetailPageState();
}

class _OfferDetailPageState extends State<OfferDetailPage> {
  VisitorOffer get offer => widget.offer;
  @override
  void initState() {
    super.initState();
    unawaited(_track());
  }

  Future<void> _track() async {
    if (offer.isDemo ||
        offer.buildingId?.isNotEmpty != true ||
        offer.id.isEmpty) {
      return;
    }
    try {
      await AppDependencies.dioClient.dio.post<void>(
        '/api/v1/buildings/${Uri.encodeComponent(offer.buildingId!)}/views',
        data: {'targetType': 'PROMOTION', 'targetId': offer.id},
      );
    } catch (_) {
      /* Analytics never blocks browsing or retries the UI operation. */
    }
  }

  bool get _linked =>
      !offer.isDemo &&
      offer.buildingId?.isNotEmpty == true &&
      offer.poiId?.isNotEmpty == true;
  void _shop(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => VisitorOfferPoiPage(offer: offer)),
  );
  void _directions(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => VisitorEventBuildingPage(
        buildingId: offer.buildingId!,
        poiId: offer.poiId!,
        openDirections: true,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    appBar: AppBar(
      title: const Text('Chi tiết ưu đãi'),
      surfaceTintColor: WayFloTokens.transparent,
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (offer.isDemo)
          const DiscoveryNotice(
            'Ưu đãi demo · Không thể sử dụng tại cửa hàng.',
            danger: true,
          ),
        _OfferHero(offer: offer),
        const SizedBox(height: 18),
        Text(offer.title, style: WayFloTypography.title1),
        if (offer.benefitLabel?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              offer.benefitLabel!,
              style: WayFloTypography.headline.copyWith(
                color: WayFloTokens.brandBlue,
              ),
            ),
          ),
        if (offer.validityLabel?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: WayFloTokens.brandBlue,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(offer.validityLabel!)),
              ],
            ),
          ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: WayFloTokens.radiusCard,
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: ListTile(
            leading: const Icon(
              Icons.storefront_outlined,
              size: 22,
              color: WayFloTokens.brandBlue,
            ),
            title: Text(
              offer.merchantName,
              style: const TextStyle(fontWeight: WayFloTypography.semibold),
            ),
            subtitle: Text(
              [
                offer.buildingName,
                if (offer.floorName?.isNotEmpty == true) offer.floorName!,
              ].join(' · '),
            ),
            trailing: _linked ? const Icon(Icons.chevron_right) : null,
            onTap: _linked ? () => _shop(context) : null,
          ),
        ),
        const SizedBox(height: 24),
        const Text('Thông tin chương trình', style: WayFloTypography.headline),
        const SizedBox(height: 8),
        Text(
          offer.description.isEmpty
              ? 'Chưa có mô tả ưu đãi.'
              : offer.description,
          style: WayFloTypography.body,
        ),
        if (offer.terms.trim().isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text('Điều kiện áp dụng', style: WayFloTypography.headline),
          const SizedBox(height: 8),
          Text(offer.terms, style: WayFloTypography.body),
        ],
        if (widget.onOpenBuilding != null)
          TextButton(
            onPressed: widget.onOpenBuilding,
            child: const Text('Xem tòa nhà'),
          ),
      ],
    ),
    bottomNavigationBar: !_linked
        ? null
        : SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WayFloButton(
                  label: 'Chỉ đường đến cửa hàng',
                  icon: Icons.near_me_outlined,
                  onPressed: () => _directions(context),
                ),
                TextButton(
                  onPressed: () => _shop(context),
                  child: const Text('Xem cửa hàng'),
                ),
              ],
            ),
          ),
  );
}

class _OfferHero extends StatelessWidget {
  const _OfferHero({required this.offer});

  final VisitorOffer offer;

  String get _status => offer.isDemo
      ? 'Dữ liệu xem trước'
      : offer.isOngoing
      ? 'Đang diễn ra'
      : 'Sắp diễn ra';

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: WayFloTokens.radiusCard,
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppImageThumbnail(
            url: offer.bannerUrl,
            width: double.infinity,
            height: double.infinity,
            radius: 0,
            icon: Icons.local_offer_outlined,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [WayFloTokens.transparent, WayFloTokens.mediaShadow],
                stops: [.48, 1],
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: offer.isDemo
                    ? WayFloTokens.mediaScrim
                    : WayFloTokens.gradientHighlight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_offer_outlined,
                    color: WayFloTokens.bgPrimary,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    _status,
                    style: const TextStyle(
                      color: WayFloTokens.bgPrimary,
                      fontSize: WayFloTypography.compactBodySize,
                      fontWeight: WayFloTypography.semibold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

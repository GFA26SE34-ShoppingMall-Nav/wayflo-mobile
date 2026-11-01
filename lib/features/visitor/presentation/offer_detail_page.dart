import 'dart:async';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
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
  Widget build(BuildContext context) => BuildingSkyBackground(
    child: DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Chi tiết ưu đãi'),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (offer.isDemo)
            const DiscoveryNotice(
              'Ưu đãi demo · Không thể sử dụng tại cửa hàng.',
              danger: true,
            ),
          if (offer.bannerUrl?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: AppImageThumbnail(
                  url: offer.bannerUrl,
                  width: double.infinity,
                  height: double.infinity,
                  radius: 20,
                  icon: Icons.local_offer_outlined,
                ),
              ),
            ),
          Text(
            offer.isDemo
                ? 'Dữ liệu xem trước'
                : offer.isOngoing
                ? 'Đang diễn ra'
                : 'Sắp diễn ra',
            style: const TextStyle(
              color: WfDashColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            offer.title,
            style: const TextStyle(
              fontSize: 24,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: WfDashColors.text,
            ),
          ),
          if (offer.benefitLabel?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                offer.benefitLabel!,
                style: const TextStyle(color: WfDashColors.primary),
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
                    color: WfDashColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(offer.validityLabel!)),
                ],
              ),
            ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: ListTile(
              leading: const Icon(
                Icons.storefront_outlined,
                size: 22,
                color: WfDashColors.primary,
              ),
              title: Text(
                offer.merchantName,
                style: const TextStyle(fontWeight: FontWeight.w600),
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
          const Text(
            'Thông tin chương trình',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            offer.description.isEmpty
                ? 'Chưa có mô tả ưu đãi.'
                : offer.description,
            style: const TextStyle(fontSize: 15, height: 1.6),
          ),
          if (offer.terms.trim().isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Điều kiện áp dụng',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              offer.terms,
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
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
                  FilledButton.icon(
                    onPressed: () => _directions(context),
                    icon: const Icon(Icons.near_me_outlined, size: 20),
                    label: const Text('Chỉ đường đến cửa hàng'),
                  ),
                  TextButton(
                    onPressed: () => _shop(context),
                    child: const Text('Xem cửa hàng'),
                  ),
                ],
              ),
            ),
    ),
  );
}

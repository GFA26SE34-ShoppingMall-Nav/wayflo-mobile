import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import '../data/visitor_offer.dart';
import '../data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';
import 'visitor_widgets.dart';

/// Resolve actual placement; a floor reference is not a navigable map space.
class VisitorOfferPoiPage extends StatefulWidget {
  const VisitorOfferPoiPage({super.key, required this.offer, this.source});
  final VisitorOffer offer;
  final BuildingPoiSource? source;
  @override
  State<VisitorOfferPoiPage> createState() => _VisitorOfferPoiPageState();
}

class _VisitorOfferPoiPageState extends State<VisitorOfferPoiPage> {
  late Future<BuildingPoi> _poi = _read();
  Future<BuildingPoi> _read() =>
      (widget.source ??
              ApiBuildingPoiSource.visitor(AppDependencies.dioClient.dio))
          .detail(
            widget.offer.buildingId!,
            widget.offer.poiId!,
            source: ViewSource.promotion,
          );

  @override
  Widget build(BuildContext context) => FutureBuilder<BuildingPoi>(
    future: _poi,
    builder: (_, snapshot) {
      final data = snapshot.data;
      if (data != null) {
        final poi = VisitorPoi(
          id: data.id,
          name: data.name,
          description: data.description,
          buildingId: widget.offer.buildingId,
          buildingName: widget.offer.buildingName,
          floorId: data.floorId,
          floorName: widget.offer.floorName,
          spaceId: data.spaceId,
          placed: data.placed,
          metadata: data.metadata,
          openingHours: data.openingHours,
        );
        return VisitorPoiDetailPage(poi: poi, detailLoader: (_) async => poi);
      }
      return BuildingSkyBackground(
        child: DashVisitorScaffold(
          modern: true,
          background: null,
          backgroundColor: WayFloTokens.transparent,
          appBar: AppBar(
            leading: Navigator.canPop(context) ? const AppBackButton() : null,
            title: const Text('Nơi áp dụng ưu đãi'),
          ),
          body: Center(
            child: snapshot.hasError
                ? VisitorStateCard(
                    icon: Icons.storefront_outlined,
                    title: 'Chưa tải được địa điểm',
                    message:
                        'Cửa hàng có thể đã thay đổi hoặc không còn được hiển thị.',
                    action: 'Thử lại',
                    onAction: () => setState(() => _poi = _read()),
                  )
                : const WayFloLoading(label: 'Đang tải địa điểm…'),
          ),
        ),
      );
    },
  );
}

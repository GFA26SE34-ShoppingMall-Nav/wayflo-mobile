import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'visitor_widgets.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';

/// A building event has no guaranteed POI destination. Open its map without
/// inventing a location or route inside the building.
class VisitorEventBuildingPage extends StatefulWidget {
  const VisitorEventBuildingPage({
    super.key,
    required this.buildingId,
    this.loader,
    this.poiId,
    this.poiSource,
    this.openDirections = false,
    this.journeyTitle,
    this.onJourneyCompleted,
  });
  final String buildingId;
  final Future<BuildingModel> Function(String)? loader;
  final String? poiId;
  final BuildingPoiSource? poiSource;
  final bool openDirections;
  final String? journeyTitle;
  final VoidCallback? onJourneyCompleted;
  @override
  State<VisitorEventBuildingPage> createState() =>
      _VisitorEventBuildingPageState();
}

class _VisitorEventBuildingPageState extends State<VisitorEventBuildingPage> {
  late Future<BuildingModel> _building = _read();
  BuildingPoi? _poi;
  Future<BuildingModel> _read() async {
    if (widget.poiId?.isNotEmpty == true) {
      final poi =
          await (widget.poiSource ??
                  ApiBuildingPoiSource.visitor(AppDependencies.dioClient.dio))
              .detail(widget.buildingId, widget.poiId!);
      if (poi.id != widget.poiId ||
          !poi.placed ||
          poi.spaceId?.isNotEmpty != true) {
        throw StateError('Event POI has no published map location');
      }
      _poi = poi;
    }
    if (widget.loader != null) {
      return widget.loader!(widget.buildingId);
    }
    final response = await AppDependencies.dioClient.dio.get<Object?>(
      '/api/v1/buildings/${Uri.encodeComponent(widget.buildingId)}',
    );
    final body = ApiResponseDecoder.tryDecodeMap(response.data);
    final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
    if (body?['success'] != true || data == null) {
      throw StateError('Invalid building');
    }
    final building = BuildingModel.fromJson(data);
    if (building.id != widget.buildingId) {
      throw StateError('Invalid building');
    }
    return building;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<BuildingModel>(
    future: _building,
    builder: (_, snapshot) {
      if (snapshot.hasData) {
        return Building3DPage(
          building: snapshot.data!,
          initialPoiId: _poi?.id,
          initialSpaceId: _poi?.spaceId,
          openDirectionsToInitialPoi: widget.openDirections,
          journeyTitle: widget.journeyTitle,
          onJourneyCompleted: widget.onJourneyCompleted,
        );
      }
      return BuildingSkyBackground(
        child: DashVisitorScaffold(
          modern: true,
          background: null,
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              widget.openDirections
                  ? 'Chỉ đường đến cửa hàng'
                  : 'Tòa nhà tổ chức',
            ),
          ),
          body: Center(
            child: snapshot.hasError
                ? VisitorStateCard(
                    icon: Icons.apartment_outlined,
                    title: widget.poiId == null
                        ? 'Chưa mở được tòa nhà'
                        : widget.openDirections
                        ? 'Chưa mở được vị trí cửa hàng'
                        : 'Chưa mở được vị trí sự kiện',
                    message: widget.poiId == null
                        ? 'Tòa nhà có thể không còn được hiển thị. Vui lòng thử lại.'
                        : 'POI chưa có vị trí trên bản đồ hoặc chưa tải được dữ liệu. Vui lòng thử lại.',
                    action: 'Thử lại',
                    onAction: () => setState(() {
                      _building = _read();
                    }),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

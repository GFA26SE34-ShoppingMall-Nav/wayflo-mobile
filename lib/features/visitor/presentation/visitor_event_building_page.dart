import 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/directions_loading_view.dart';
import 'visitor_event_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';

Widget eventBuildingDetailsDestination(
  BuildingModel building, {
  ViewSource openedFrom = ViewSource.event,
}) => BuildingDetailsPage(
  building: building,
  backLabel: 'Quay lại sự kiện',
  openedFrom: openedFrom,
);

/// A building event has no guaranteed POI destination. Open its map without
/// inventing a location or route inside the building.
class VisitorEventBuildingPage extends StatefulWidget {
  const VisitorEventBuildingPage({
    super.key,
    required this.buildingId,
    this.loader,
    this.poiId,
    this.place,
    this.poiSource,
    this.openDirections = false,
    this.previewBeforeDirections = false,
    this.journeyTitle,
    this.onJourneyCompleted,
    this.viewSource = ViewSource.event,
  });
  final String buildingId;
  final ViewSource viewSource;
  final Future<BuildingModel> Function(String)? loader;
  final String? poiId;
  final VisitorEventPlace? place;
  final BuildingPoiSource? poiSource;
  final bool openDirections;
  final bool previewBeforeDirections;
  final String? journeyTitle;
  final VoidCallback? onJourneyCompleted;
  @override
  State<VisitorEventBuildingPage> createState() =>
      _VisitorEventBuildingPageState();
}

class _VisitorEventBuildingPageState extends State<VisitorEventBuildingPage> {
  late Future<BuildingModel> _building = _loadBuilding();
  BuildingPoi? _poi;

  Future<BuildingModel> _loadBuilding() =>
      _read().timeout(const Duration(seconds: 12));
  Future<BuildingModel> _read() async {
    if (widget.place == null && widget.poiId?.isNotEmpty == true) {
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
        if (widget.place == null &&
            widget.poiId?.isNotEmpty != true &&
            !widget.openDirections) {
          return eventBuildingDetailsDestination(
            snapshot.data!,
            openedFrom: widget.viewSource,
          );
        }
        return Building3DPage(
          building: snapshot.data!,
          openedFrom: widget.viewSource,
          initialPoiId: _poi?.id,
          initialSpaceId: widget.place?.spaceId ?? _poi?.spaceId,
          initialRouteDestination: widget.openDirections && widget.place != null
              ? RouteDestination(
                  name: widget.journeyTitle ?? widget.place!.label,
                  floorTitle: widget.place!.floorName,
                  to: SpaceEndpoint(widget.place!.spaceId),
                )
              : null,
          openDirectionsToInitialPoi:
              widget.openDirections && !widget.previewBeforeDirections,
          prepareInitialPoi: widget.openDirections,
          journeyTitle: widget.journeyTitle,
          onJourneyCompleted: widget.onJourneyCompleted,
        );
      }
      if (widget.openDirections && !snapshot.hasError) {
        return const Scaffold(body: DirectionsLoadingView());
      }
      return VisitorEventScaffold(
        title: widget.openDirections
            ? widget.place != null
                  ? 'Chỉ đường đến sự kiện'
                  : 'Chỉ đường đến cửa hàng'
            : 'Tòa nhà tổ chức',
        body: Center(
          child: snapshot.hasError
              ? VisitorEventState(
                  title: widget.poiId == null
                      ? 'Chưa mở được tòa nhà'
                      : widget.openDirections
                      ? 'Chưa mở được vị trí cửa hàng'
                      : 'Chưa mở được vị trí sự kiện',
                  message: widget.poiId == null
                      ? 'Tòa nhà có thể không còn được hiển thị. Vui lòng thử lại.'
                      : 'POI chưa có vị trí trên bản đồ hoặc chưa tải được dữ liệu. Vui lòng thử lại.',
                  onRetry: () => setState(() {
                    _building = _loadBuilding();
                  }),
                )
              : const WayFloLoading(label: 'Đang tải tòa nhà…'),
        ),
      );
    },
  );
}

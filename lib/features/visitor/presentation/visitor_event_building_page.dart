import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'visitor_widgets.dart';

/// A building event has no guaranteed POI destination. Open its map without
/// inventing a location or route inside the building.
class VisitorEventBuildingPage extends StatefulWidget {
  const VisitorEventBuildingPage({
    super.key,
    required this.buildingId,
    this.loader,
  });
  final String buildingId;
  final Future<BuildingModel> Function(String)? loader;
  @override
  State<VisitorEventBuildingPage> createState() =>
      _VisitorEventBuildingPageState();
}

class _VisitorEventBuildingPageState extends State<VisitorEventBuildingPage> {
  late Future<BuildingModel> _building = _read();
  Future<BuildingModel> _read() async {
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
      if (snapshot.hasData) return Building3DPage(building: snapshot.data!);
      return DashVisitorScaffold(
        modern: true,
        background: 'soft-waves-portrait.png',
        appBar: AppBar(title: const Text('Tòa nhà tổ chức')),
        body: Center(
          child: snapshot.hasError
              ? VisitorStateCard(
                  icon: Icons.apartment_outlined,
                  title: 'Chưa mở được tòa nhà',
                  message:
                      'Tòa nhà có thể không còn được hiển thị. Vui lòng thử lại.',
                  action: 'Thử lại',
                  onAction: () => setState(() => _building = _read()),
                )
              : const CircularProgressIndicator(),
        ),
      );
    },
  );
}

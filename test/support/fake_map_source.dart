import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/floor_structure_cache.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';

class NoCache implements FloorStructureCache {
  @override
  Future<Map<String, dynamic>?> read(String floorVersionId) async => null;

  @override
  Future<void> write(String floorVersionId, Map<String, dynamic> s) async {}
}

/// Serves two floors; the first has two POIs, the second one.
class FakeMapSource extends BuildingMapRemoteDataSource {
  FakeMapSource({this.floors = defaultFloors, this.failWith, this.poiFailsWith})
    : super(Dio(), cache: NoCache());

  static const defaultFloors = [
    MapFloor(
      floorId: 'f1',
      floorVersionId: 'v1',
      name: 'Tầng 1',
      number: '1',
      displayOrder: 1,
    ),
    MapFloor(
      floorId: 'f2',
      floorVersionId: 'v2',
      name: 'Tầng 2',
      number: '2',
      displayOrder: 2,
    ),
  ];

  final List<MapFloor> floors;
  final AppException? failWith;

  /// Makes the POI detail call fail (the map itself still loads).
  final AppException? poiFailsWith;

  @override
  Future<BuildingMap> getMap(String buildingId, {ViewSource? source}) async {
    if (failWith != null) throw failWith!;
    return BuildingMap(buildingId: buildingId, floors: floors);
  }

  @override
  Future<FloorStructure> getStructure(
    String buildingId,
    MapFloor floor,
  ) async => FloorStructure(
    floorVersionId: floor.floorVersionId,
    solids: const [],
    columns: const [],
  );

  @override
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async {
    MapSpace space(String id, String? poi) => MapSpace(
      spaceId: id,
      engineKey: 'space:$id',
      floorId: floor.floorId,
      geometry: const {},
      anchorX: 0,
      anchorY: 0,
      poiId: poi,
      poiName: poi,
    );
    return floor.floorId == 'f1'
        ? [space('a', 'Highlands Coffee'), space('b', 'Zara'), space('c', null)]
        : [space('d', 'Haidilao')];
  }

  @override
  Future<PoiDetail> getPoi(
    String buildingId,
    String poiId, {
    ViewSource? source,
  }) async {
    if (poiFailsWith != null) throw poiFailsWith!;
    return PoiDetail(
      poiId: poiId,
      name: poiId,
      floorId: poiId == 'Haidilao' ? 'f2' : 'f1',
      floorName: poiId == 'Haidilao' ? 'Tầng 2' : 'Tầng 1',
      categoryName: 'Ẩm thực',
      description: 'Mô tả của $poiId',
      googleRating: 4.5,
      googleReviewCount: 120,
      openingHours: const {
        'all': [
          ['09:00', '22:00'],
        ],
      },
    );
  }
}

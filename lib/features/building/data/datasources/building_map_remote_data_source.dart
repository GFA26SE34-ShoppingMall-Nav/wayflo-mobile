import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/datasources/floor_structure_cache.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';

/// The published indoor map of a building (visitor endpoints under /buildings/{id}/map).
class BuildingMapRemoteDataSource {
  BuildingMapRemoteDataSource(this._dio, {FloorStructureCache? cache})
    : _cache = cache ?? DiskFloorStructureCache();

  final Dio _dio;
  final FloorStructureCache _cache;

  /// Structures already read in this run.
  final _structures = <String, FloorStructure>{};

  String _path(String buildingId, [String rest = '']) =>
      '${ApiConstants.buildings}/${Uri.encodeComponent(buildingId)}/map$rest';

  /// Floors with a published map; none is an empty map, not an error.
  Future<BuildingMap> getMap(String buildingId) async {
    try {
      final data = await _get(_path(buildingId));
      if (data is! Map) throw _badFormat;
      return BuildingMap.fromJson(Map<String, dynamic>.from(data));
    } on _NotFound {
      return BuildingMap(buildingId: buildingId, floors: const []);
    }
  }

  Future<FloorStructure> getStructure(String buildingId, MapFloor floor) async {
    final key = floor.floorVersionId;
    final known = _structures[key];
    if (known != null) return known;

    final cached = await _cache.read(key);
    if (cached != null) {
      return _structures[key] = FloorStructure.fromJson(cached);
    }
    final data = await _getPublished(
      _path(
        buildingId,
        '/floors/${Uri.encodeComponent(floor.floorId)}'
        '/versions/${Uri.encodeComponent(key)}/structure',
      ),
    );
    if (data is! Map) throw _badFormat;
    final structure = FloorStructure.fromJson(Map<String, dynamic>.from(data));
    await _cache.write(key, structure.toJson());
    return _structures[key] = structure;
  }

  /// Rooms change when the owner places a POI, so they are always asked for.
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async {
    final data = await _getPublished(
      _path(
        buildingId,
        '/floors/${Uri.encodeComponent(floor.floorId)}'
        '/versions/${Uri.encodeComponent(floor.floorVersionId)}/spaces',
      ),
    );
    if (data is! List) throw _badFormat;
    return data
        .whereType<Map>()
        .map(
          (item) =>
              MapSpace.fromJson(Map<String, dynamic>.from(item), floor.floorId),
        )
        .where((space) => space.spaceId.isNotEmpty)
        .toList(growable: false);
  }

  /// A POI of the published map; a 404 means it was hidden, deleted or moved.
  Future<PoiDetail> getPoi(String buildingId, String poiId) async {
    final data = await _getPublished(
      _path(buildingId, '/pois/${Uri.encodeComponent(poiId)}'),
    );
    if (data is! Map) throw _badFormat;
    return PoiDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static const _badFormat = ServerException(
    'Dữ liệu bản đồ từ máy chủ không đúng định dạng.',
  );

  /// A 404 here means the version in hand was replaced after the map was read.
  Future<Object?> _getPublished(String path) async {
    try {
      return await _get(path);
    } on _NotFound {
      throw const ServerException(
        'Bản đồ tòa nhà vừa được cập nhật. Vui lòng mở lại.',
      );
    }
  }

  Future<Object?> _get(String path) async {
    try {
      final response = await _dio.get<Object?>(path);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body == null || body['success'] == false) throw _badFormat;
      return body['data'];
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) throw const _NotFound();
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tải bản đồ tòa nhà.',
      );
    }
  }
}

/// A 404 on a map call.
final class _NotFound implements Exception {
  const _NotFound();
}

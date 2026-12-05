import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/datasources/floor_structure_cache.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'building_poi_source.dart';

class BuildingMapRemoteDataSource {
  BuildingMapRemoteDataSource(this._dio, {FloorStructureCache? cache})
    : _cache = cache ?? DiskFloorStructureCache();

  final Dio _dio;
  final FloorStructureCache _cache;

  final _structures = <String, FloorStructure>{};

  Future<
    ({
      Map<String, String> colors,
      Map<String, String> logos,
      Map<String, String> brands,
      Map<String, String> photos,
    })
  >
  getPoiPaint(String buildingId) async {
    if (_dio.options.baseUrl.isEmpty) {
      return (
        colors: const <String, String>{},
        logos: const <String, String>{},
        brands: const <String, String>{},
        photos: const <String, String>{},
      );
    }
    const palette = [
      '#fdba8c',
      '#93b8f8',
      '#9bd8a9',
      '#f6a5b8',
      '#8fd3e4',
      '#f5d97a',
      '#c9a8f2',
      '#8fd6c8',
    ];
    final source = ApiBuildingPoiSource.visitor(_dio);
    final categoriesFuture = source.categories().catchError(
      (Object _) => <PoiOption>[],
    );
    final firstPage = await source.list(buildingId, size: 100);
    final categories = await categoriesFuture;
    final ids = categories.map((c) => c.id).toSet().toList()..sort();
    final colors = {
      for (var i = 0; i < ids.length; i++) ids[i]: palette[i % palette.length],
    };
    final poiColors = <String, String>{};
    final logos = <String, String>{};
    final brands = <String, String>{};
    final photos = <String, String>{};
    for (var page = 0; page < 100; page++) {
      final batch = page == 0
          ? firstPage
          : await source.list(buildingId, page: page, size: 100);
      for (final poi in batch.items) {
        final color = colors[poi.categoryId];
        if (color != null) poiColors[poi.id] = color;
        final logo = poi.metadata.logoUrl;
        if (logo != null) logos[poi.id] = logo;
        if (poi.metadata.images.firstOrNull case final photo?) {
          photos[poi.id] = photo;
        }
        if (poi.metadata.brandId case final brandId?) brands[poi.id] = brandId;
      }
      if (!batch.hasMore || batch.items.isEmpty) break;
    }
    return (colors: poiColors, logos: logos, brands: brands, photos: photos);
  }

  Future<String?> getBrandLogo(String brandId) async {
    final data = await _get('/api/v1/brands/${Uri.encodeComponent(brandId)}');
    return data is Map ? PoiMetadata.readLogoUrl(data['logoUrl']) : null;
  }

  String _path(String buildingId, [String rest = '']) =>
      '${ApiConstants.buildings}/${Uri.encodeComponent(buildingId)}/map$rest';

  final _bundledSpaces = <String, List<MapSpace>>{};
  Map<String, MapKiosk>? _bundledKiosks;

  Future<BuildingMap> getMap(String buildingId, {ViewSource? source}) async {
    try {
      final data = await _get(
        '${_path(buildingId)}?include=spaces,kiosks,connectors'
        '${source == null ? '' : '&source=${source.wire}'}',
      );
      if (data is! Map) throw _badFormat;
      final json = Map<String, dynamic>.from(data);
      final map = BuildingMap.fromJson(json);
      _bundledSpaces.clear();
      final spaces = json['spaces'];
      if (spaces is Map) {
        for (final floor in map.floors) {
          final rows = spaces[floor.floorVersionId];
          if (rows is List) {
            _bundledSpaces[floor.floorVersionId] = _spacesOf(rows, floor);
          }
        }
      }
      final kiosks = json['kiosks'];
      _bundledKiosks = kiosks is List ? _kiosksOf(kiosks) : null;
      return map;
    } on _NotFound {
      return BuildingMap(buildingId: buildingId, floors: const []);
    }
  }

  static List<MapSpace> _spacesOf(List<Object?> rows, MapFloor floor) => rows
      .whereType<Map>()
      .map(
        (item) =>
            MapSpace.fromJson(Map<String, dynamic>.from(item), floor.floorId),
      )
      .where((space) => space.spaceId.isNotEmpty)
      .toList(growable: false);

  static Map<String, MapKiosk> _kiosksOf(List<Object?> rows) {
    final kiosks = [
      for (final item in rows.whereType<Map>())
        MapKiosk.fromJson(Map<String, dynamic>.from(item)),
    ];
    return {for (final kiosk in kiosks) kiosk.kioskId: kiosk};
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

  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async {
    final bundled = _bundledSpaces.remove(floor.floorVersionId);
    if (bundled != null) return bundled;
    final data = await _getPublished(
      _path(
        buildingId,
        '/floors/${Uri.encodeComponent(floor.floorId)}'
        '/versions/${Uri.encodeComponent(floor.floorVersionId)}/spaces',
      ),
    );
    if (data is! List) throw _badFormat;
    return _spacesOf(data, floor);
  }

  Future<Map<String, MapKiosk>> getKiosks(String buildingId) async {
    final bundled = _bundledKiosks;
    if (bundled != null) {
      _bundledKiosks = null;
      return bundled;
    }
    try {
      final data = await _get(_path(buildingId, '/kiosks'));
      if (data is! List) return const {};
      return _kiosksOf(data);
    } on Object {
      return const {};
    }
  }

  Future<PoiDetail> getPoi(
    String buildingId,
    String poiId, {
    ViewSource? source,
  }) async {
    final data = await _getPublished(
      _path(
        buildingId,
        '/pois/${Uri.encodeComponent(poiId)}'
        '${source == null ? '' : '?source=${source.wire}'}',
      ),
    );
    if (data is! Map) throw _badFormat;
    return PoiDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static const _badFormat = ServerException(
    'Dữ liệu bản đồ từ máy chủ không đúng định dạng.',
  );

  Future<Object?> _getPublished(String path) async {
    try {
      return await _get(path);
    } on _NotFound {
      throw const ServerException(
        'Không tìm thấy dữ liệu bản đồ yêu cầu. Vui lòng mở lại.',
      );
    }
  }

  Future<Object?> _get(String path) async {
    try {
      final response = await _dio.get<Object?>(path);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body == null) throw _badFormat;
      if (body['success'] == false) {
        throw ApiErrorResponseMapper.toException(
          body,
          statusCode: response.statusCode,
        );
      }
      return body['data'];
    } on DioException catch (error) {
      final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
      final failure = body?['error'];
      if (error.response?.statusCode == 404 &&
          (failure is! Map || failure['code'] == 'RESOURCE_NOT_FOUND')) {
        throw const _NotFound();
      }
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

final class _NotFound implements Exception {
  const _NotFound();
}

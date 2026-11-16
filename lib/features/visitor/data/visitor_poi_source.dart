import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';

class VisitorPoi {
  const VisitorPoi({
    required this.id,
    required this.name,
    this.description = '',
    this.buildingId,
    this.buildingName,
    this.floorId,
    this.floorName,
    this.spaceId,
    this.placed = false,
    this.metadata = const PoiMetadata(),
    this.openingHours = const {},
    this.categoryName,
  });
  final String id, name, description;
  final String? buildingId, buildingName, floorId, floorName, spaceId;
  final bool placed;
  final PoiMetadata metadata;
  final Map<String, List<List<String>>> openingHours;
  final String? categoryName;
  factory VisitorPoi.fromJson(Map<String, dynamic> json) => VisitorPoi(
    id: json['poiId']?.toString() ?? '',
    name: json['poiName']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    buildingId: json['buildingId']?.toString(),
    buildingName: json['buildingName']?.toString(),
    floorId: json['floorId']?.toString(),
    floorName: json['floorName']?.toString(),
    spaceId: json['spaceId']?.toString(),
    placed: json['placed'] == true,
    metadata: PoiMetadata.fromJson(json),
    openingHours: PoiDetail.fromJson(json).openingHours,
    categoryName: json['categoryName']?.toString(),
  );
  Map<String, dynamic> toJson() => {
    'poiId': id,
    'poiName': name,
    'description': description,
    'buildingId': buildingId,
    'buildingName': buildingName,
    'floorId': floorId,
    'floorName': floorName,
    'spaceId': spaceId,
    'placed': placed,
    ...metadata.toJson(),
    'openingHours': openingHours,
    'categoryName': categoryName,
  };
  String get locationLabel {
    final labels = [
      buildingName,
      floorName,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).toList();
    return labels.isEmpty
        ? 'Chưa cập nhật thông tin vị trí'
        : labels.join(' · ');
  }
}

class VisitorPoiPage {
  const VisitorPoiPage(this.items, this.hasMore);
  final List<VisitorPoi> items;
  final bool hasMore;
  factory VisitorPoiPage.decode(Object? response) {
    final body = ApiResponseDecoder.tryDecodeMap(response);
    if (body?['success'] == false) {
      throw const ServerException('Không thể tìm địa điểm lúc này.');
    }
    final data = ApiResponseDecoder.tryDecodeMap(body?['data'] ?? response);
    final content = data?['content'];
    if (content is! List) {
      throw const ServerException('Kết quả tìm kiếm không đúng định dạng.');
    }
    return VisitorPoiPage(
      content
          .whereType<Map>()
          .map((v) => VisitorPoi.fromJson(Map<String, dynamic>.from(v)))
          .where((v) => v.id.isNotEmpty && v.name.trim().isNotEmpty)
          .toList(),
      data?['last'] == false,
    );
  }
}

class VisitorPoiSource {
  const VisitorPoiSource(this.dio);
  final Dio dio;
  Future<String?> logoFor(VisitorPoi poi) async {
    if (poi.metadata.logoUrl != null) return poi.metadata.logoUrl;
    final brandId = poi.metadata.brandId;
    if (brandId == null || brandId.isEmpty) return null;
    try {
      final response = await dio.get<Object?>(
        '/api/v1/brands/${Uri.encodeComponent(brandId)}',
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      return body?['success'] == true
          ? PoiMetadata.readLogoUrl(data?['logoUrl'])
          : null;
    } on DioException {
      return null;
    }
  }

  Future<VisitorPoi> detail(VisitorPoi summary, {ViewSource? source}) async {
    final buildingId = summary.buildingId;
    if (buildingId == null || buildingId.isEmpty) {
      throw const ServerException(
        'Địa điểm chưa có thông tin tòa nhà. Vui lòng tìm lại.',
      );
    }
    try {
      final response = await dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/pois/${Uri.encodeComponent(summary.id)}',
        queryParameters: {if (source != null) 'source': source.wire},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (body?['success'] != true ||
          data == null ||
          data['poiId'] != summary.id) {
        throw const ServerException('Chi tiết địa điểm không đúng định dạng.');
      }
      final categoryName = data['categoryName']?.toString();
      return VisitorPoi.fromJson({
        ...data,
        'buildingId': data['buildingId'] ?? buildingId,
        'buildingName': data['buildingName'] ?? summary.buildingName,
        'floorName': data['floorName'] ?? summary.floorName,
        'categoryName': categoryName,
        'logoUrl':
            data['logoUrl'] ?? data['brandLogoUrl'] ?? summary.metadata.logoUrl,
        'brandId': data['brandId'] ?? summary.metadata.brandId,
      });
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không tải được chi tiết địa điểm. Vui lòng thử lại.',
      );
    }
  }

  static const _pageSize = 20;

  Future<VisitorPoiPage> search(
    String keyword,
    int page, {
    String? categoryId,
    SearchTrigger trigger = SearchTrigger.typing,
  }) async {
    if (keyword.trim().isNotEmpty) {
      final result = await ApiSearchSource(dio).search(
        keyword.trim(),
        trigger: trigger,
        types: const [SearchResultType.poi],
        page: page,
        size: _pageSize,
      );
      final section = result.sections
          .where((s) => s.type == SearchResultType.poi)
          .firstOrNull;
      final items = [
        for (final item in section?.items ?? const <SearchItem>[])
          if (categoryId == null || item.categoryId == categoryId)
            VisitorPoi.fromJson({
              'poiId': item.id,
              'poiName': item.name,
              'description': item.description,
              'buildingId': item.buildingId,
              'buildingName': item.buildingName,
              'floorId': item.floorId,
              'floorName': item.floorName,
              'spaceId': item.spaceId,
              'placed': item.spaceId != null,
              'categoryId': item.categoryId,
            }),
      ];
      return VisitorPoiPage(
        items,
        (section?.total ?? 0) > (page + 1) * _pageSize,
      );
    }
    try {
      final response = await dio.get<Object?>(
        '/api/v1/pois',
        queryParameters: {
          if (keyword.trim().isNotEmpty) 'keyword': keyword,
          'categoryId': ?categoryId,
          'page': page,
          'size': _pageSize,
        },
      );
      return VisitorPoiPage.decode(response.data);
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tải địa điểm. Kiểm tra kết nối và thử lại.',
      );
    }
  }
}

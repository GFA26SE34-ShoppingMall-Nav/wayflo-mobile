import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';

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
  });
  final String id, name, description;
  final String? buildingId, buildingName, floorId, floorName, spaceId;
  final bool placed;
  final PoiMetadata metadata;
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
  Future<VisitorPoiPage> search(
    String keyword,
    int page, {
    String? categoryId,
  }) async {
    try {
      final response = await dio.get<Object?>(
        '/api/v1/pois',
        queryParameters: {
          if (keyword.trim().isNotEmpty) 'keyword': keyword,
          'categoryId': ?categoryId,
          'page': page,
          'size': 20,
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

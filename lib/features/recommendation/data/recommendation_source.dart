import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';

abstract class RecommendationSource {
  Future<Recommendations> fetch(
    RecommendationSurface surface, {
    String? buildingId,
    String? floorId,
    String? poiId,
    int? limit,
  });

  Future<void> click(String recommendationId, String poiId);
}

class ApiRecommendationSource implements RecommendationSource {
  const ApiRecommendationSource(this._dio);

  final Dio _dio;

  static const _path = '/api/v1/recommendations';

  @override
  Future<Recommendations> fetch(
    RecommendationSurface surface, {
    String? buildingId,
    String? floorId,
    String? poiId,
    int? limit,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        _path,
        queryParameters: {
          'surface': surface.wire,
          'buildingId': ?buildingId,
          'floorId': ?floorId,
          'poiId': ?poiId,
          'limit': ?limit,
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw const ServerException('Không thể tải gợi ý lúc này.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (data == null) {
        throw const ServerException('Gợi ý không đúng định dạng.');
      }
      return Recommendations.fromJson(data);
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tải gợi ý. Kiểm tra kết nối và thử lại.',
      );
    }
  }

  @override
  Future<void> click(String recommendationId, String poiId) async {
    try {
      await _dio.post<Object?>(
        '$_path/${Uri.encodeComponent(recommendationId)}/click',
        data: {'poiId': poiId},
      );
    } on Object {
      return;
    }
  }
}

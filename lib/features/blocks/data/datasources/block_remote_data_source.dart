import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';

/// Temporary map closures used when routing visitors.
class BlockRemoteDataSource {
  BlockRemoteDataSource(this._dio);

  final Dio _dio;

  String _building(String buildingId, String rest) =>
      '${ApiConstants.buildings}/${Uri.encodeComponent(buildingId)}$rest';

  /// What is in force on the map now, for any signed-in person.
  Future<MapBlocks> mapBlocks(String buildingId) async {
    final data = await _call(
      () => _dio.get<Object?>(_building(buildingId, '/map/blocks')),
    );
    if (data is! Map) throw _badFormat;
    return MapBlocks.fromJson(Map<String, dynamic>.from(data));
  }

  static const _badFormat = ServerException(
    'Dữ liệu chặn lối từ máy chủ không đúng định dạng.',
  );

  Future<Object?> _call(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body == null) throw _badFormat;
      if (body['success'] != true) {
        throw ApiErrorResponseMapper.toException(
          body,
          statusCode: response.statusCode,
        );
      }
      return body['data'];
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  AppException _failure(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const NetworkException();
    }
    return ApiErrorResponseMapper.toException(
      error.response?.data,
      statusCode: error.response?.statusCode,
      fallbackMessage: 'Không thể xử lý chặn lối. Vui lòng thử lại.',
    );
  }
}

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_models.dart';

class StartPointRemoteDataSource {
  StartPointRemoteDataSource(this._dio);

  final Dio _dio;

  Future<ResolvedStartPoint> resolve(String code) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/start-points/${Uri.encodeComponent(code)}',
        queryParameters: const {'channel': 'APP'},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = body?['data'];
      if (body == null || body['success'] == false || data is! Map) {
        throw const ServerException(
          'Dữ liệu mã QR từ máy chủ không đúng định dạng.',
        );
      }
      return ResolvedStartPoint.fromJson(Map<String, dynamic>.from(data));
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
    if (error.response?.statusCode == 404) {
      return const RouteException(
        'START_POINT_NOT_FOUND',
        'Mã QR này không còn dùng được. Hãy chọn một địa điểm gần bạn.',
      );
    }
    return ApiErrorResponseMapper.toException(
      error.response?.data,
      statusCode: error.response?.statusCode,
      fallbackMessage: 'Không đọc được mã QR. Vui lòng thử lại.',
    );
  }
}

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

  static const _messages = {
    'BLOCK_ALREADY_EXISTS': 'Chỗ này đã được chặn trong khoảng giờ đó.',
    'BLOCK_OVER': 'Chặn lối này đã hết giờ hoặc đã được gỡ.',
  };

  Future<Object?> _call(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body == null || body['success'] != true) throw _badFormat;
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
    final status = error.response?.statusCode;
    final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
    final failure = body?['error'];
    final details = failure is Map ? failure['details'] : null;
    final detailCode = details is Map ? details['code']?.toString() : null;
    final code = failure is Map ? failure['code']?.toString() : null;
    if (code == 'FEATURE_NOT_IN_PACKAGE' ||
        code == 'QUOTA_EXCEEDED' ||
        code == 'TENANT_SUSPENDED' ||
        code == 'PASSWORD_CHANGE_REQUIRED') {
      return ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: status,
        fallbackMessage:
            'Tòa nhà chưa đáp ứng điều kiện sử dụng tính năng này.',
      );
    }
    if (detailCode != null && _messages.containsKey(detailCode)) {
      return ServerException(_messages[detailCode]!);
    }
    if (status == 403 || code == 'FORBIDDEN') {
      return const ServerException(
        'Bạn chỉ chặn lối được khi đang trong ca làm, và chỉ sửa được chặn lối do bạn tạo.',
      );
    }
    if (status == 404) {
      return const ServerException(
        'Chỗ này không còn trên bản đồ đang dùng của tòa nhà.',
      );
    }
    if (status == 400) {
      return const ServerException(
        'Thông tin chưa hợp lệ. Nhân viên chỉ chặn tối đa 24 giờ.',
      );
    }
    return ApiErrorResponseMapper.toException(
      error.response?.data,
      statusCode: status,
      fallbackMessage: 'Không thể xử lý chặn lối. Vui lòng thử lại.',
    );
  }
}

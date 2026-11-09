import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

/// Walking routes over a building's published map (`POST /buildings/{id}/map/routes`).
class RouteRemoteDataSource {
  RouteRemoteDataSource(this._dio);

  final Dio _dio;

  Future<RouteResult> findRoute(
    String buildingId, {
    required RouteEndpoint from,
    required RouteEndpoint to,
    RouteMode mode = RouteMode.fastest,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '${ApiConstants.buildings}/${Uri.encodeComponent(buildingId)}/map/routes',
        data: {
          'from': from.toJson(),
          'to': to.toJson(),
          'mode': mode.code,
          'language': 'vi',
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = body?['data'];
      if (body == null || body['success'] == false || data is! Map) {
        throw const ServerException(
          'Dữ liệu lộ trình từ máy chủ không đúng định dạng.',
        );
      }
      return RouteResult.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (error) {
      throw _failure(error);
    }
  }

  static const _messages = {
    'ROUTE_NOT_FOUND': 'Không tìm thấy đường đi giữa hai địa điểm này.',
    'POI_NOT_PLACED': 'Địa điểm này chưa có trên bản đồ.',
    'PLACE_NOT_ROUTABLE': 'Chưa dẫn đường được tới địa điểm này.',
    'DESTINATION_BLOCKED': 'Địa điểm này đang tạm đóng.',
    'ROUTE_BLOCKED': 'Các lối tới đây đang tạm đóng.',
    'ESCALATOR_DIRECTION_UNKNOWN':
        'Chưa tìm được đường: một số thang cuốn của toà nhà chưa được đặt chiều chạy.',
    'PLACE_NOT_REACHABLE': 'Khu vực này không mở cho khách.',
  };

  AppException _failure(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const NetworkException();
    }
    final status = error.response?.statusCode;
    final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
    // The backend wraps a failure as {success: false, error: {code, message, details}}.
    final failure = body?['error'];
    final details = failure is Map ? failure['details'] : body?['details'];
    final code = details is Map ? details['code']?.toString() : null;
    if (status == 409 && code != null && _messages.containsKey(code)) {
      if (code == 'DESTINATION_BLOCKED' || code == 'ROUTE_BLOCKED') {
        final blocks = details is Map ? details['blocks'] : null;
        final notices = blocks is List
            ? [
                for (final block in blocks.whereType<Map>())
                  RouteNotice.fromJson(Map<String, dynamic>.from(block)),
              ]
            : const <RouteNotice>[];
        return RouteBlockedException(
          code,
          notices.isEmpty
              ? _messages[code]!
              : '${notices.first.sentence}${code == 'ROUTE_BLOCKED' ? ' Chưa có đường khác.' : ''}',
          notices: notices,
        );
      }
      return RouteException(code, _messages[code]!);
    }
    if (status == 404) {
      return const RouteException(
        'NOT_FOUND',
        'Bản đồ hoặc địa điểm không còn khả dụng. Vui lòng mở lại tòa nhà.',
      );
    }
    return ApiErrorResponseMapper.toException(
      error.response?.data,
      statusCode: status,
      fallbackMessage: 'Không thể tìm đường. Vui lòng thử lại.',
    );
  }
}

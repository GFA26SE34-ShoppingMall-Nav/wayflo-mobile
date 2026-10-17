import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';

/// Temporary blocks of a building: what visitors' routes go around (`/buildings/{id}/map/blocks`) and what staff
/// close and lift (`/buildings/{id}/blocks`).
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

  Future<List<ConnectorInfo>> connectors(String buildingId) async {
    final data = await _call(
      () => _dio.get<Object?>(_building(buildingId, '/map/connectors')),
    );
    if (data is! List) throw _badFormat;
    return [
      for (final item in data.whereType<Map>())
        ConnectorInfo.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  /// In force and still to come; with [history] the over, lifted and orphaned ones too.
  Future<List<TemporaryBlock>> list(
    String buildingId, {
    bool history = false,
  }) async {
    final data = await _call(
      () => _dio.get<Object?>(
        _building(buildingId, '/blocks'),
        queryParameters: history ? {'history': true} : null,
      ),
    );
    if (data is! List) throw _badFormat;
    return [
      for (final item in data.whereType<Map>())
        TemporaryBlock.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  /// Closes [targetId] (a space, POI, connector or connector stop, as [target] says) until [endTime].
  Future<TemporaryBlock> create(
    String buildingId, {
    required BlockTarget target,
    required String targetId,
    required BlockReason reason,
    required DateTime endTime,
    String? note,
  }) async {
    final data = await _call(
      () => _dio.post<Object?>(
        _building(buildingId, '/blocks'),
        data: {
          'targetType': target.code,
          'targetId': targetId,
          'reasonCode': reason.code,
          if (note != null && note.trim().isNotEmpty) 'reason': note.trim(),
          'endTime': endTime.toUtc().toIso8601String(),
        },
      ),
    );
    if (data is! Map) throw _badFormat;
    return TemporaryBlock.fromJson(Map<String, dynamic>.from(data));
  }

  Future<TemporaryBlock> extend(
    String buildingId,
    String blockId,
    DateTime endTime,
  ) async {
    final data = await _call(
      () => _dio.patch<Object?>(
        _building(buildingId, '/blocks/${Uri.encodeComponent(blockId)}'),
        data: {'endTime': endTime.toUtc().toIso8601String()},
      ),
    );
    if (data is! Map) throw _badFormat;
    return TemporaryBlock.fromJson(Map<String, dynamic>.from(data));
  }

  /// Lifts a block: the way opens again at once.
  Future<void> cancel(String buildingId, String blockId) async {
    await _call(
      () => _dio.post<Object?>(
        _building(buildingId, '/blocks/${Uri.encodeComponent(blockId)}/cancel'),
      ),
    );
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

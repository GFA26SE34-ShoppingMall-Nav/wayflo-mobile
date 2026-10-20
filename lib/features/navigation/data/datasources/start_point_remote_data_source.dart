import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

class ResolvedStartPoint {
  const ResolvedStartPoint({
    required this.code,
    required this.buildingId,
    required this.buildingName,
    required this.floorId,
    required this.floorName,
    required this.x,
    required this.y,
    required this.label,
    this.landmark,
    this.needsCheck = false,
  });

  final String code, buildingId, buildingName, floorId, floorName, label;
  final double x, y;
  final String? landmark;
  final bool needsCheck;

  factory ResolvedStartPoint.fromJson(Map<String, dynamic> json) =>
      ResolvedStartPoint(
        code: json['code']?.toString() ?? '',
        buildingId: json['buildingId']?.toString() ?? '',
        buildingName: json['buildingName']?.toString() ?? '',
        floorId: json['floorId']?.toString() ?? '',
        floorName:
            json['floorName']?.toString() ??
            json['floorNumber']?.toString() ??
            '',
        x: (json['x'] as num?)?.toDouble() ?? 0,
        y: (json['y'] as num?)?.toDouble() ?? 0,
        label: json['label']?.toString() ?? '',
        landmark: json['landmark']?.toString(),
        needsCheck: json['needsCheck'] == true,
      );
}

class StartPointRemoteDataSource {
  const StartPointRemoteDataSource(this._dio);
  final Dio _dio;

  Future<ResolvedStartPoint> resolve(String code) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/start-points/${Uri.encodeComponent(code)}',
        queryParameters: const {'channel': 'APP'},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (body?['success'] == false || data == null) {
        throw const ServerException('Mã điểm bắt đầu không hợp lệ.');
      }
      return ResolvedStartPoint.fromJson(data);
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể đọc điểm bắt đầu từ mã QR.',
      );
    }
  }
}

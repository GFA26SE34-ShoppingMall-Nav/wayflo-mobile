import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

class IncidentCreateInput {
  const IncidentCreateInput({
    required this.category,
    required this.description,
    this.floorId,
    this.poiId,
    this.locationNote,
    this.x,
    this.y,
    this.photos = const [],
  });

  final String category, description;
  final String? floorId, poiId, locationNote;
  final double? x, y;
  final List<Uint8List> photos;
}

abstract interface class IncidentSource {
  Future<Map<String, dynamic>> create(
    String buildingId,
    IncidentCreateInput input,
  );
  Future<List<Map<String, dynamic>>> mine({int page = 0, int size = 20});
  Future<Map<String, dynamic>> detail(String reportId);
  Future<void> cancel(String reportId);
  Future<List<Map<String, dynamic>>> staffReports(
    String buildingId, {
    String? status,
    String? category,
    bool mine = false,
    int page = 0,
    int size = 20,
  });
  Future<Map<String, dynamic>> staffDetail(String buildingId, String reportId);
  Future<Map<String, dynamic>> accept(String buildingId, String reportId);
  Future<Map<String, dynamic>> resolve(
    String buildingId,
    String reportId, {
    required String note,
  });
}

class ApiIncidentSource implements IncidentSource {
  const ApiIncidentSource(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> create(
    String buildingId,
    IncidentCreateInput input,
  ) async {
    final form = FormData.fromMap({
      'category': input.category,
      'description': input.description,
      'floorId': ?input.floorId,
      'poiId': ?input.poiId,
      'locationNote': ?input.locationNote,
      'x': ?input.x,
      'y': ?input.y,
      'photos': [
        for (var i = 0; i < input.photos.length; i++)
          MultipartFile.fromBytes(
            input.photos[i],
            filename: 'incident-${i + 1}.jpg',
          ),
      ],
    });
    return _map(
      () => _dio.post<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/incident-reports',
        data: form,
      ),
      'Không thể gửi báo cáo sự cố.',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> mine({int page = 0, int size = 20}) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '/api/v1/accounts/me/incident-reports',
        queryParameters: {'page': page, 'size': size},
      ),
      'Không thể tải báo cáo sự cố.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    if (map == null || map['content'] is! List) {
      throw const ServerException('Dữ liệu danh sách báo cáo không hợp lệ.');
    }
    final items = map['content'] as List;
    return [
      for (final item in items)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  @override
  Future<Map<String, dynamic>> detail(String reportId) => _map(
    () => _dio.get<Object?>(
      '/api/v1/accounts/me/incident-reports/${Uri.encodeComponent(reportId)}',
    ),
    'Không thể tải báo cáo sự cố.',
  );

  @override
  Future<void> cancel(String reportId) async {
    await _value(
      () => _dio.post<Object?>(
        '/api/v1/accounts/me/incident-reports/${Uri.encodeComponent(reportId)}/cancel',
      ),
      'Không thể hủy báo cáo sự cố.',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> staffReports(
    String buildingId, {
    String? status,
    String? category,
    bool mine = false,
    int page = 0,
    int size = 20,
  }) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/incident-reports',
        queryParameters: {
          'status': ?status,
          'category': ?category,
          'mine': mine,
          'page': page,
          'size': size,
        },
      ),
      'Không thể tải danh sách sự cố.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    final items = map?['content'] is List ? map!['content'] as List : const [];
    return [
      for (final item in items)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  @override
  Future<Map<String, dynamic>> staffDetail(
    String buildingId,
    String reportId,
  ) => _map(
    () => _dio.get<Object?>(
      '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/incident-reports/${Uri.encodeComponent(reportId)}',
    ),
    'Không thể tải chi tiết sự cố.',
  );

  @override
  Future<Map<String, dynamic>> accept(
    String buildingId,
    String reportId,
  ) => _map(
    () => _dio.post<Object?>(
      '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/incident-reports/${Uri.encodeComponent(reportId)}/accept',
    ),
    'Không thể nhận xử lý sự cố.',
  );

  @override
  Future<Map<String, dynamic>> resolve(
    String buildingId,
    String reportId, {
    required String note,
  }) => _map(
    () => _dio.post<Object?>(
      '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/incident-reports/${Uri.encodeComponent(reportId)}/resolve',
      data: {'note': note},
    ),
    'Không thể hoàn tất sự cố.',
  );

  Future<Map<String, dynamic>> _map(
    Future<Response<Object?>> Function() call,
    String fallback,
  ) async {
    final data = await _value(call, fallback);
    final map = ApiResponseDecoder.tryDecodeMap(data);
    if (map == null) throw ServerException('$fallback Dữ liệu không hợp lệ.');
    return map;
  }

  Future<Object?> _value(
    Future<Response<Object?>> Function() call,
    String fallback,
  ) async {
    try {
      final response = await call();
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) throw ServerException(fallback);
      return body?['data'];
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: fallback,
      );
    }
  }
}

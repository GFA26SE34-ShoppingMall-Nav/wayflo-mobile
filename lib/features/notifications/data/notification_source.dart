import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

class WayfloNotification {
  const WayfloNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
    this.targetType,
    this.targetId,
    this.buildingId,
  });

  final String id, type, title, body;
  final DateTime? createdAt;
  final bool read;
  final String? targetType, targetId, buildingId;

  factory WayfloNotification.fromJson(Map<String, dynamic> json) =>
      WayfloNotification(
        id: json['notificationId']?.toString() ?? '',
        type: json['type']?.toString() ?? 'ACCOUNT',
        title: json['title']?.toString() ?? '',
        body: json['body']?.toString() ?? '',
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
        read: json['read'] == true,
        targetType: json['targetType']?.toString(),
        targetId: json['targetId']?.toString(),
        buildingId: json['buildingId']?.toString(),
      );
}

abstract interface class NotificationSource {
  Future<List<WayfloNotification>> inbox({
    String? type,
    bool unreadOnly = false,
    int page = 0,
    int size = 20,
  });
  Future<int> unreadCount();
  Future<void> markRead(String notificationId);
  Future<void> markAllRead();
  Future<Map<String, bool>> preferences();
  Future<Map<String, bool>> updatePreferences(Map<String, bool> values);
  Future<List<Map<String, dynamic>>> devices();
  Future<Map<String, dynamic>> registerDevice({
    required String token,
    required String platform,
  });
  Future<void> unregisterDevice(String token);
}

class ApiNotificationSource implements NotificationSource {
  const ApiNotificationSource(this._dio);
  final Dio _dio;
  static const _base = '/api/v1/accounts/me';

  @override
  Future<List<WayfloNotification>> inbox({
    String? type,
    bool unreadOnly = false,
    int page = 0,
    int size = 20,
  }) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '$_base/notifications',
        queryParameters: {
          'type': ?type,
          'unreadOnly': unreadOnly,
          'page': page,
          'size': size,
        },
      ),
      'Không thể tải thông báo.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    final content = map?['content'] is List
        ? map!['content'] as List
        : const [];
    return [
      for (final raw in content)
        if (raw is Map)
          WayfloNotification.fromJson(Map<String, dynamic>.from(raw)),
    ];
  }

  @override
  Future<int> unreadCount() async {
    final data = await _value(
      () => _dio.get<Object?>('$_base/notifications/unread-count'),
      'Không thể tải số thông báo chưa đọc.',
    );
    if (data is num) return data.toInt();
    final map = ApiResponseDecoder.tryDecodeMap(data);
    return (map?['count'] as num?)?.toInt() ??
        (map?['unreadCount'] as num?)?.toInt() ??
        0;
  }

  @override
  Future<void> markRead(String notificationId) async {
    await _value(
      () => _dio.post<Object?>(
        '$_base/notifications/${Uri.encodeComponent(notificationId)}/read',
      ),
      'Không thể đánh dấu đã đọc.',
    );
  }

  @override
  Future<void> markAllRead() async {
    await _value(
      () => _dio.post<Object?>('$_base/notifications/read-all'),
      'Không thể đánh dấu tất cả đã đọc.',
    );
  }

  @override
  Future<Map<String, bool>> preferences() async {
    final data = await _value(
      () => _dio.get<Object?>('$_base/notification-preferences'),
      'Không thể tải tùy chọn thông báo.',
    );
    final list = data is List ? data : const [];
    return {
      for (final raw in list)
        if (raw is Map && raw['type'] != null)
          raw['type'].toString(): raw['enabled'] == true,
    };
  }

  @override
  Future<Map<String, bool>> updatePreferences(Map<String, bool> values) async {
    final data = await _value(
      () => _dio.put<Object?>('$_base/notification-preferences', data: values),
      'Không thể lưu tùy chọn thông báo.',
    );
    if (data is List) {
      return {
        for (final raw in data)
          if (raw is Map && raw['type'] != null)
            raw['type'].toString(): raw['enabled'] == true,
      };
    }
    return values;
  }

  @override
  Future<List<Map<String, dynamic>>> devices() async {
    final data = await _value(
      () => _dio.get<Object?>('$_base/devices'),
      'Không thể tải thiết bị thông báo.',
    );
    final list = data is List ? data : const [];
    return [
      for (final raw in list)
        if (raw is Map) Map<String, dynamic>.from(raw),
    ];
  }

  @override
  Future<Map<String, dynamic>> registerDevice({
    required String token,
    required String platform,
  }) async {
    final data = await _value(
      () => _dio.post<Object?>(
        '$_base/devices',
        data: {'token': token, 'platform': platform},
      ),
      'Không thể đăng ký thiết bị nhận thông báo.',
    );
    return ApiResponseDecoder.tryDecodeMap(data) ?? const {};
  }

  @override
  Future<void> unregisterDevice(String token) async {
    await _value(
      () => _dio.delete<Object?>(
        '$_base/devices',
        queryParameters: {'token': token},
      ),
      'Không thể hủy đăng ký thiết bị.',
    );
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

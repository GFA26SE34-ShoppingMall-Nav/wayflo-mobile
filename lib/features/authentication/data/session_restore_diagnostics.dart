import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

/// Only allowlisted metadata: never log headers, bodies or stored credentials.
abstract final class SessionRestoreDiagnostics {
  static String describe(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status != null) {
        if (status == 404) {
          return 'Không tìm thấy dữ liệu tài khoản của phiên đã lưu (HTTP 404).';
        }
        if (status == 403) {
          return 'Máy chủ từ chối quyền truy cập phiên (HTTP 403).';
        }
        if (status >= 500) {
          return 'Máy chủ gặp lỗi khi khôi phục phiên (HTTP $status).';
        }
        return 'Chưa khôi phục được phiên (HTTP $status).';
      }
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout =>
          'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
        DioExceptionType.connectionError || DioExceptionType.badCertificate =>
          'App chưa kết nối được máy chủ. Vui lòng kiểm tra kết nối.',
        _ => 'Request khôi phục phiên chưa hoàn tất. Vui lòng thử lại.',
      };
    }
    if (error is PlatformException) {
      return 'Chưa đọc được phiên trong bộ nhớ bảo mật của thiết bị.';
    }
    if (error is FormatException || error is TypeError) {
      return 'Dữ liệu tài khoản máy chủ trả về chưa đúng định dạng.';
    }
    return 'Chưa thể khôi phục phiên. Vui lòng thử lại.';
  }

  static String metadata(Object error) {
    if (error is FormatException) {
      final reason = switch (error.message) {
        'Invalid refresh response' => 'refresh_response',
        'Incomplete refresh response' => 'refresh_missing_fields',
        'Invalid account response' => 'account_response',
        'Missing account email' => 'account_missing_email',
        _ => 'unknown',
      };
      return 'kind=FormatException reason=$reason';
    }
    if (error is! DioException) return 'kind=${error.runtimeType}';
    final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
    final rawError = body?['error'];
    final rawCode = rawError is Map ? rawError['code'] : null;
    final code =
        rawCode is String && RegExp(r'^[A-Z_]{1,64}$').hasMatch(rawCode)
        ? rawCode
        : 'unknown';
    final path = Uri.tryParse(error.requestOptions.path)?.path;
    final endpoint =
        path == '/api/v1/accounts/me' || path == '/api/v1/auth/refresh'
        ? path
        : 'other';
    final uri = Uri.tryParse(error.requestOptions.baseUrl);
    final server = uri == null || uri.host.isEmpty
        ? 'unknown'
        : '${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
    return 'kind=${error.type.name} http=${error.response?.statusCode ?? 0} code=$code endpoint=$endpoint server=$server';
  }
}

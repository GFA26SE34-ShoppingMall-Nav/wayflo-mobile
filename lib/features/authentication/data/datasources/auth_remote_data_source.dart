import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/authentication/data/models/auth_session_model.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.login,
        data: {'email': email.trim(), 'password': password},
      );

      final body = response.data;
      if (body == null) {
        throw const ServerException('Phản hồi từ máy chủ không hợp lệ.');
      }

      if (body['success'] != true) {
        throw ApiErrorResponseMapper.toException(
          body,
          fallbackMessage: 'Đăng nhập không thành công.',
        );
      }

      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Phản hồi đăng nhập thiếu dữ liệu.');
      }

      return AuthSessionModel.fromJson(data);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Đăng nhập không thành công.',
      );
    } on FormatException {
      throw const ServerException('Dữ liệu đăng nhập không đúng định dạng.');
    }
  }
}

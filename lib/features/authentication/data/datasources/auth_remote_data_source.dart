import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/authentication/data/models/auth_session_model.dart';
import 'package:wayflo_mobile/features/authentication/data/models/pending_registration_model.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    final body = await _post(
      ApiConstants.login,
      data: {'email': email.trim(), 'password': password},
      invalidResponseMessage: 'Phản hồi đăng nhập không hợp lệ.',
      fallbackMessage: 'Đăng nhập không thành công.',
      unauthorizedAsInvalidCredentials: true,
    );

    try {
      return AuthSessionModel.fromJson(
        _readDataMap(body, message: 'Phản hồi đăng nhập thiếu dữ liệu.'),
      );
    } on FormatException {
      throw const ServerException('Dữ liệu đăng nhập không đúng định dạng.');
    }
  }

  Future<AuthSessionModel> googleLogin({required String idToken}) async {
    final body = await _post(
      ApiConstants.googleLogin,
      data: {'idToken': idToken.trim()},
      invalidResponseMessage: 'Phản hồi đăng nhập Google không hợp lệ.',
      fallbackMessage: 'Đăng nhập với Google không thành công.',
    );

    try {
      return AuthSessionModel.fromJson(
        _readDataMap(body, message: 'Phản hồi đăng nhập Google thiếu dữ liệu.'),
      );
    } on FormatException {
      throw const ServerException(
        'Dữ liệu đăng nhập Google không đúng định dạng.',
      );
    }
  }

  Future<PendingRegistrationModel> registerVisitor({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? dateOfBirth,
    String? gender,
    String? routeMode,
    String? visitorId,
  }) async {
    final data = <String, dynamic>{
      'email': email.trim(),
      'password': password,
      'fullName': fullName.trim(),
    };

    final normalizedPhone = phone?.trim();
    if (normalizedPhone != null && normalizedPhone.isNotEmpty) {
      data['phoneNumber'] = normalizedPhone;
      data['phone'] = normalizedPhone;
    }

    final normalizedDob = dateOfBirth?.trim();
    if (normalizedDob != null && normalizedDob.isNotEmpty) {
      data['dateOfBirth'] = normalizedDob;
    }

    final normalizedGender = gender?.trim();
    if (normalizedGender != null && normalizedGender.isNotEmpty) {
      data['gender'] = normalizedGender;
    }

    final normalizedRouteMode = routeMode?.trim();
    if (normalizedRouteMode != null && normalizedRouteMode.isNotEmpty) {
      data['routeMode'] = normalizedRouteMode;
    }

    final normalizedVisitorId = visitorId?.trim();
    if (normalizedVisitorId != null && normalizedVisitorId.isNotEmpty) {
      data['visitorId'] = normalizedVisitorId;
    }

    final body = await _post(
      ApiConstants.registerVisitor,
      data: data,
      invalidResponseMessage: 'Phản hồi đăng ký không hợp lệ.',
      fallbackMessage: 'Đăng ký tài khoản không thành công.',
    );

    try {
      return PendingRegistrationModel.fromJson(
        _readDataMap(body, message: 'Phản hồi đăng ký thiếu dữ liệu.'),
      );
    } on FormatException {
      throw const ServerException('Dữ liệu đăng ký không đúng định dạng.');
    }
  }

  Future<AuthSessionModel> verifyEmail({
    required String email,
    required String token,
  }) async {
    final body = await _post(
      ApiConstants.verifyEmail,
      data: {'email': email.trim(), 'token': token.trim()},
      invalidResponseMessage: 'Phản hồi xác thực email không hợp lệ.',
      fallbackMessage: 'Xác thực email không thành công.',
    );

    try {
      return AuthSessionModel.fromJson(
        _readDataMap(body, message: 'Phản hồi xác thực thiếu dữ liệu.'),
      );
    } on FormatException {
      throw const ServerException('Dữ liệu xác thực không đúng định dạng.');
    }
  }

  Future<void> resendVerification({required String email}) async {
    await _post(
      ApiConstants.resendVerification,
      data: {'email': email.trim()},
      invalidResponseMessage: 'Phản hồi gửi lại mã không hợp lệ.',
      fallbackMessage: 'Không thể gửi lại mã xác thực.',
    );
  }

  Future<void> forgotPassword({required String email}) async {
    await _post(
      ApiConstants.forgotPassword,
      data: {'email': email.trim()},
      invalidResponseMessage: 'Phản hồi quên mật khẩu không hợp lệ.',
      fallbackMessage: 'Không thể gửi mã đặt lại mật khẩu.',
    );
  }

  Future<void> verifyResetOtp({
    required String email,
    required String token,
  }) async {
    await _post(
      ApiConstants.verifyResetOtp,
      data: {'email': email.trim(), 'token': token.trim()},
      invalidResponseMessage: 'Phản hồi xác thực OTP không hợp lệ.',
      fallbackMessage: 'Không thể xác thực mã OTP.',
    );
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    await _post(
      ApiConstants.resetPassword,
      data: {
        'email': email.trim(),
        'token': token.trim(),
        'newPassword': newPassword,
      },
      invalidResponseMessage: 'Phản hồi đặt lại mật khẩu không hợp lệ.',
      fallbackMessage: 'Đặt lại mật khẩu không thành công.',
    );
  }

  Future<void> logout({required String refreshToken}) async {
    try {
      await _dio.post<Object?>(
        ApiConstants.logout,
        data: {'refreshToken': refreshToken},
      );
    } on DioException catch (error) {
      // A 401 on logout just means the token was already invalid — that's fine.
      if (error.response?.statusCode == 401) return;
      rethrow;
    }
  }

  /// Đổi mật khẩu cho tài khoản đang đăng nhập.
  /// Staff dùng sau khi nhận mật khẩu tạm từ invitation.
  /// POST /api/v1/accounts/me/change-password
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _post(
      ApiConstants.changePassword,
      data: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
      invalidResponseMessage: 'Phản hồi đổi mật khẩu không hợp lệ.',
      fallbackMessage: 'Đổi mật khẩu không thành công.',
    );
  }

  /// Kích hoạt tài khoản được mời (Manager/Staff) bằng email + mã mời + mật khẩu mới.
  /// POST /api/v1/auth/accept-invitation → trả về AuthSession.
  Future<AuthSessionModel> acceptInvitation({
    required String email,
    required String token,
    required String password,
  }) async {
    final body = await _post(
      ApiConstants.acceptInvitation,
      data: {
        'email': email.trim(),
        'token': token.trim(),
        'password': password,
      },
      invalidResponseMessage: 'Phản hồi kích hoạt tài khoản không hợp lệ.',
      fallbackMessage: 'Kích hoạt tài khoản không thành công.',
    );

    try {
      return AuthSessionModel.fromJson(
        _readDataMap(
          body,
          message: 'Phản hồi kích hoạt tài khoản thiếu dữ liệu.',
        ),
      );
    } on FormatException {
      throw const ServerException(
        'Dữ liệu kích hoạt tài khoản không đúng định dạng.',
      );
    }
  }

  /// Gửi lại mã lời mời khi mã đã hết hạn.
  /// POST /api/v1/auth/invitation/resend
  Future<void> resendInvitation({required String email}) async {
    await _post(
      ApiConstants.resendInvitation,
      data: {'email': email.trim()},
      invalidResponseMessage: 'Phản hồi gửi lại lời mời không hợp lệ.',
      fallbackMessage: 'Không thể gửi lại mã lời mời.',
    );
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    required Map<String, dynamic> data,
    required String invalidResponseMessage,
    required String fallbackMessage,
    bool unauthorizedAsInvalidCredentials = false,
  }) async {
    try {
      final response = await _dio.post<Object?>(path, data: data);

      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body == null) {
        throw ServerException(invalidResponseMessage);
      }

      if (body['success'] != true) {
        throw ApiErrorResponseMapper.toException(
          body,
          statusCode: response.statusCode,
          fallbackMessage: fallbackMessage,
        );
      }

      return body;
    } on DioException catch (error) {
      final responseData = error.response?.data;
      final responseBody = ApiResponseDecoder.tryDecodeMap(responseData);
      final apiError = responseBody?['error'];
      final errorCode = apiError is Map ? apiError['code'] : null;
      final errorMessage = apiError is Map ? apiError['message'] : null;
      final errorDetails = apiError is Map ? apiError['details'] : null;
      debugPrint(
        '[AuthApi] POST ${error.requestOptions.uri} failed: '
        'status=${error.response?.statusCode}, '
        'dioType=${error.type.name}, bodyType=${responseData.runtimeType}, '
        'errorCode=$errorCode, message=$errorMessage, details=$errorDetails',
      );

      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      if (unauthorizedAsInvalidCredentials &&
          error.response?.statusCode == 401) {
        throw const InvalidCredentialsException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: fallbackMessage,
      );
    }
  }

  Map<String, dynamic> _readDataMap(
    Map<String, dynamic> body, {
    required String message,
  }) {
    final data = body['data'];
    if (data is! Map) {
      throw ServerException(message);
    }

    return Map<String, dynamic>.from(data);
  }
}

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage);

  final TokenStorage _tokenStorage;

  static const _publicAuthPaths = <String>{
    ApiConstants.login,
    ApiConstants.googleLogin,
    ApiConstants.registerVisitor,
    ApiConstants.verifyEmail,
    ApiConstants.resendVerification,
    ApiConstants.forgotPassword,
    ApiConstants.verifyResetOtp,
    ApiConstants.resetPassword,
    ApiConstants.refresh,
    ApiConstants.logout,
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_publicAuthPaths.contains(options.path)) {
      options.headers.remove('Authorization');
      handler.next(options);
      return;
    }

    final token = await _tokenStorage.readAccessToken();

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }
}

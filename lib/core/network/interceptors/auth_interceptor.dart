import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';

/// Interceptor that:
/// 1. Attaches `Authorization: Bearer <accessToken>` to every protected request.
/// 2. On a 401 response, tries to silently refresh the access token once using
///    the stored refresh token.  If the refresh succeeds the original request is
///    retried with the new token.  If the refresh itself returns 401 the tokens
///    are cleared so the app knows the session has fully expired.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, this._dio);

  final TokenStorage _tokenStorage;
  final Dio _dio;

  /// Paths that do NOT need an Authorization header and should NOT trigger the
  /// token-refresh logic on a 401 (they are part of the auth flow itself).
  static const _publicPaths = <String>{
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
    // Invitation flow — no token yet (staff activating their account)
    ApiConstants.acceptInvitation,
    ApiConstants.resendInvitation,
  };

  // ── onRequest ─────────────────────────────────────────────────────────────

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_publicPaths.contains(options.path)) {
      options.headers.remove('Authorization');
      return handler.next(options);
    }

    final token = await _tokenStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  // ── onError ───────────────────────────────────────────────────────────────

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;

    // Only handle 401 on protected endpoints that have not already been retried.
    if (statusCode != 401 ||
        _publicPaths.contains(path) ||
        err.requestOptions.extra['_retried'] == true) {
      return handler.next(err);
    }

    debugPrint('[AuthInterceptor] 401 on $path — attempting token refresh…');

    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _tokenStorage.clear();
      return handler.next(err);
    }

    try {
      final refreshResponse = await _dio.post<Object?>(
        ApiConstants.refresh,
        data: {'refreshToken': refreshToken},
        options: Options(extra: {'_retried': true}),
      );

      final body = refreshResponse.data;
      if (body is! Map) throw const FormatException('Bad refresh response');
      final data = body['data'];
      if (data is! Map) throw const FormatException('Missing data in refresh response');

      final newAccess = data['accessToken']?.toString() ?? '';
      final newRefresh = data['refreshToken']?.toString() ?? '';

      if (newAccess.isEmpty || newRefresh.isEmpty) {
        throw const FormatException('Empty tokens in refresh response');
      }

      await _tokenStorage.saveTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );

      debugPrint('[AuthInterceptor] Token refreshed — retrying original request.');

      // Retry the original request with the new access token.
      final retryOptions = err.requestOptions
        ..headers['Authorization'] = 'Bearer $newAccess'
        ..extra['_retried'] = true;

      final retryResponse = await _dio.fetch<Object?>(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (refreshErr) {
      if (refreshErr.response?.statusCode == 401) {
        debugPrint('[AuthInterceptor] Refresh returned 401 — session expired.');
        await _tokenStorage.clear();
      }
      return handler.next(refreshErr);
    } on Object catch (e) {
      debugPrint('[AuthInterceptor] Refresh error: $e');
      return handler.next(err);
    }
  }
}

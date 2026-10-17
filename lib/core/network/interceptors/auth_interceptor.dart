import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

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
  Future<String>? _refreshing;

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

    try {
      // A sibling request may already have rotated the pair. Reuse that token
      // instead of submitting the same refresh token again (BE revokes reuse).
      final current = await _tokenStorage.readAccessToken();
      final String newAccess;
      if (current != null &&
          current.isNotEmpty &&
          err.requestOptions.headers['Authorization'] != 'Bearer $current') {
        newAccess = current;
      } else {
        final pending = _refreshing ??= _refreshAccess();
        try {
          newAccess = await pending;
        } finally {
          if (identical(_refreshing, pending)) _refreshing = null;
        }
      }

      debugPrint(
        '[AuthInterceptor] Token refreshed — retrying original request.',
      );

      // Retry the original request with the new access token.
      final retryOptions = err.requestOptions
        ..headers['Authorization'] = 'Bearer $newAccess'
        ..extra['_retried'] = true;

      // An upload's multipart stream was consumed by the first HTTP attempt.
      // Recreate it before retrying after token refresh.
      final requestData = retryOptions.data;
      if (requestData is FormData) {
        retryOptions.data = requestData.clone();
      }

      final retryResponse = await _dio.fetch<Object?>(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (refreshErr) {
      return handler.next(refreshErr);
    } on Object catch (e) {
      debugPrint('[AuthInterceptor] Refresh error: $e');
      return handler.next(err);
    }
  }

  Future<String> _refreshAccess() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _tokenStorage.clear();
      throw const FormatException('No saved refresh token');
    }
    try {
      final response = await _dio.post<Object?>(
        ApiConstants.refresh,
        data: {'refreshToken': refreshToken},
        options: Options(extra: {'_retried': true}),
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      final access = data?['accessToken'];
      final refresh = data?['refreshToken'];
      if (body?['success'] != true ||
          access is! String ||
          access.isEmpty ||
          refresh is! String ||
          refresh.isEmpty) {
        throw const FormatException('Incomplete refresh response');
      }
      // Do not restore a session if the user signed out while refreshing.
      if (await _tokenStorage.readRefreshToken() != refreshToken) {
        throw const FormatException('Session changed while refreshing');
      }
      await _tokenStorage.saveTokens(
        accessToken: access,
        refreshToken: refresh,
      );
      return access;
    } on DioException catch (error) {
      final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
      final failure = body?['error'];
      if ((error.response?.statusCode == 401 ||
              (failure is Map && failure['code'] == 'ACCOUNT_NOT_ACTIVE')) &&
          await _tokenStorage.readRefreshToken() == refreshToken) {
        await _tokenStorage.clear();
      }
      rethrow;
    }
  }
}

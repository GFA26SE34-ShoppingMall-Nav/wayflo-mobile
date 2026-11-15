import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/features/profile/data/models/user_account_model.dart';

/// Null means signed out. Network/storage/server errors must remain retryable:
/// they are not evidence that the saved session has expired.
class SessionRestorer {
  const SessionRestorer(this._dio, this._storage);
  final Dio _dio;
  final TokenStorage _storage;

  Future<UserAccountModel?> restore() async {
    final access = await _storage.readAccessToken();
    final refresh = await _storage.readRefreshToken();
    if (access == null || access.isEmpty) {
      if (refresh == null || refresh.isEmpty) return null;
    } else {
      try {
        return await _profile();
      } on DioException catch (error) {
        if (_accountNoLongerExists(error) || _accountInactive(error)) {
          await _storage.clear();
          return null;
        }
        // This backend's Spring Security entry point also returns 403 when
        // the access token is invalid. Only probe refresh here at startup;
        // a normal forbidden feature request must not be treated as logout.
        final status = error.response?.statusCode;
        if (status != 401 && status != 403) rethrow;
        if (status == 403 && error.requestOptions.extra['_retried'] == true) {
          rethrow;
        }
      }
    }

    // The interceptor may already have rejected and cleared a revoked pair.
    // Never retry the refresh token captured before that request.
    final currentRefresh = await _storage.readRefreshToken();
    if (currentRefresh == null || currentRefresh.isEmpty) {
      await _storage.clear();
      return null;
    }
    try {
      final response = await _dio.post<Object?>(
        ApiConstants.refresh,
        data: {'refreshToken': currentRefresh},
      );
      final data = _data(response.data, refresh: true);
      final newAccess = data['accessToken'];
      final newRefresh = data['refreshToken'];
      if (newAccess is! String ||
          newAccess.isEmpty ||
          newRefresh is! String ||
          newRefresh.isEmpty) {
        throw const FormatException('Incomplete refresh response');
      }
      await _storage.saveTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode != 401 &&
          !_accountInactive(error) &&
          !_accountNoLongerExists(error)) {
        rethrow;
      }
      await _storage.clear();
      return null;
    }
    try {
      return await _profile();
    } on DioException catch (error) {
      if (error.response?.statusCode != 401 &&
          !_accountNoLongerExists(error) &&
          !_accountInactive(error)) {
        rethrow;
      }
      await _storage.clear();
      return null;
    }
  }

  bool _accountInactive(DioException error) {
    final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
    final failure = body?['error'];
    return error.response?.statusCode == 403 &&
        failure is Map &&
        failure['code'] == 'ACCOUNT_NOT_ACTIVE';
  }

  bool _accountNoLongerExists(DioException error) {
    if (error.response?.statusCode != 404 ||
        error.requestOptions.path != ApiConstants.accountMe) {
      return false;
    }
    final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
    final apiError = body?['error'];
    // An absent endpoint must stay retryable; only a confirmed missing account
    // invalidates the saved credentials.
    return body?['success'] == false &&
        apiError is Map &&
        apiError['code'] == 'RESOURCE_NOT_FOUND' &&
        body?['message'] == 'Account not found';
  }

  Future<UserAccountModel?> _profile() async {
    final response = await _dio.get<Object?>(ApiConstants.accountMe);
    final user = UserAccountModel.fromJson(_data(response.data));
    if (user.email.isEmpty) {
      throw const FormatException('Missing account email');
    }
    if (user.role != 'VISITOR') {
      await _storage.clear();
      return null;
    }
    return user;
  }

  Map<String, dynamic> _data(Object? body, {bool refresh = false}) {
    final decoded = ApiResponseDecoder.tryDecodeMap(body);
    if (decoded?['success'] != true || decoded?['data'] is! Map) {
      throw FormatException(
        refresh ? 'Invalid refresh response' : 'Invalid account response',
      );
    }
    return Map<String, dynamic>.from(decoded!['data'] as Map);
  }
}

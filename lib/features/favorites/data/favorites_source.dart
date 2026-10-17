import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_models.dart';

/// The buildings and POIs a visitor saved, kept on their account. Saving and
/// removing can be repeated without harm. Every call throws an [AppException]
/// when it fails: the visitor asked for it, so they are told.
abstract class FavoritesSource {
  Future<FavoriteList> list();

  Future<FavoriteIds> ids();

  Future<void> setBuilding(String buildingId, bool saved);

  Future<void> setPoi(String poiId, bool saved);
}

class ApiFavoritesSource implements FavoritesSource {
  const ApiFavoritesSource(this._dio);

  final Dio _dio;

  static const _base = '/api/v1/accounts/me/favorites';

  @override
  Future<FavoriteList> list() async =>
      FavoriteList.fromJson(await _data(() => _dio.get<Object?>(_base)));

  @override
  Future<FavoriteIds> ids() async =>
      FavoriteIds.fromJson(await _data(() => _dio.get<Object?>('$_base/ids')));

  @override
  Future<void> setBuilding(String buildingId, bool saved) => _toggle(
    'buildings',
    buildingId,
    saved,
    saved ? 'Không thể lưu tòa nhà.' : 'Không thể bỏ lưu tòa nhà.',
  );

  @override
  Future<void> setPoi(String poiId, bool saved) => _toggle(
    'pois',
    poiId,
    saved,
    saved ? 'Không thể lưu địa điểm.' : 'Không thể bỏ lưu địa điểm.',
  );

  Future<void> _toggle(
    String kind,
    String id,
    bool saved,
    String fallback,
  ) async {
    final url = '$_base/$kind/${Uri.encodeComponent(id)}';
    try {
      final response = await (saved
          ? _dio.put<Object?>(url)
          : _dio.delete<Object?>(url));
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (response.statusCode != 204 && body?['success'] != true) {
        throw ServerException(fallback);
      }
    } on DioException catch (error) {
      throw _failure(error, fallback);
    }
  }

  Future<Map<String, dynamic>> _data(
    Future<Response<Object?>> Function() call,
  ) async {
    try {
      final response = await call();
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true) {
        throw const ServerException('Không thể tải danh sách đã lưu.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (data == null) {
        throw const ServerException('Danh sách đã lưu không đúng định dạng.');
      }
      return data;
    } on DioException catch (error) {
      throw _failure(
        error,
        'Không thể tải danh sách đã lưu. Kiểm tra kết nối và thử lại.',
      );
    }
  }

  AppException _failure(DioException error, String fallback) =>
      ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: fallback,
      );
}

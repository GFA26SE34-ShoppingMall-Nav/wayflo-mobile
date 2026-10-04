import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';

class PersonalizationRemoteDataSource {
  const PersonalizationRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<PoiCategoryModel>> getPoiCategories() async {
    try {
      final response = await _dio.get<Object?>(ApiConstants.poiCategories);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }

      final data = body['data'];
      if (data is! List) {
        throw const ServerException('Danh sách danh mục không đúng định dạng.');
      }

      return data
          .map(
            (item) => PoiCategoryModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false);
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
        fallbackMessage: 'Không thể tải danh mục.',
      );
    } on FormatException {
      throw const ServerException('Dữ liệu danh mục không đúng định dạng.');
    } on TypeError {
      throw const ServerException('Dữ liệu danh mục không đúng định dạng.');
    }
  }

  Future<void> updatePreferences({
    required String routeMode,
    required List<String> preferredCategories,
    required bool personalizationEnabled,
    required String occupation,
    required List<String> visitPurpose,
  }) async {
    try {
      final response = await _dio.put<Object?>(
        ApiConstants.preferences,
        data: {
          'routeMode': routeMode,
          'preferredCategories': preferredCategories,
          'personalizationEnabled': personalizationEnabled,
          'description': {
            'occupation': occupation,
            'visitPurpose': visitPurpose,
          },
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body != null && body['success'] == false) {
        throw ServerException(_readErrorMessage(body));
      }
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
        fallbackMessage: 'Không thể lưu sở thích.',
      );
    }
  }

  String _readErrorMessage(Object? body) {
    if (body is Map<String, dynamic>) {
      final error = body['error'];
      if (error is Map<String, dynamic>) {
        return error['message'] as String? ?? 'Không thể tải dữ liệu.';
      }
    }
    return 'Không thể tải dữ liệu.';
  }
}

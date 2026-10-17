import 'package:dio/dio.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/personalization/data/models/user_preferences_model.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';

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

  Future<UserPreferencesModel> getPreferences() async {
    try {
      final response = await _dio.get<Object?>(ApiConstants.preferences);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }

      final data = body['data'];
      if (data is! Map) {
        throw const ServerException('Thông tin sở thích không đúng định dạng.');
      }

      return UserPreferencesModel.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (error) {
      final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
      final detail = body?['error'];
      if (error.response?.statusCode == 404 &&
          detail is Map &&
          detail['code'] == 'RESOURCE_NOT_FOUND' &&
          detail['message'] == 'Visitor preference not found') {
        // PUT creates the record. This is an explicit, unsaved empty state,
        // not invented saved preferences or a fallback for other API failures.
        return const UserPreferencesModel(
          routeMode: 'FASTEST',
          preferredCategories: [],
          personalizationEnabled: false,
          occupation: '',
          visitPurpose: [],
          isConfigured: false,
        );
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw const NetworkException();
      }

      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tải thông tin sở thích.',
      );
    }
  }

  Future<PersonalizationOptions> getPersonalizationOptions() async {
    try {
      final response = await _dio.get<Object?>(
        ApiConstants.personalizationOptions,
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);

      if (body == null || body['success'] != true) {
        throw ServerException(_readErrorMessage(body));
      }

      final data = body['data'];
      if (data is! Map) {
        throw const ServerException(
          'Danh sách tuỳ chọn cá nhân hoá không đúng định dạng.',
        );
      }

      final visitorTypesData = data['visitorTypes'];
      final visitPurposesData = data['visitPurposes'];
      final poiCategoriesData = data['poiCategories'];

      final visitorTypes = visitorTypesData is List
          ? visitorTypesData
                .map(
                  (e) =>
                      OptionItem.fromJson(Map<String, dynamic>.from(e as Map)),
                )
                .toList()
          : <OptionItem>[];

      final visitPurposes = visitPurposesData is List
          ? visitPurposesData
                .map(
                  (e) =>
                      OptionItem.fromJson(Map<String, dynamic>.from(e as Map)),
                )
                .toList()
          : <OptionItem>[];

      List<PoiCategory> poiCategories;
      if (poiCategoriesData is List) {
        poiCategories = poiCategoriesData
            .map(
              (e) => PoiCategoryModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ).toEntity(),
            )
            .toList();
      } else {
        poiCategories = await _getPoiCategoriesOrEmpty();
      }

      return PersonalizationOptions(
        visitorTypes: visitorTypes,
        visitPurposes: visitPurposes,
        poiCategories: poiCategories,
      );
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
        fallbackMessage: 'Không thể tải các lựa chọn cá nhân hoá.',
      );
    }
  }

  Future<List<PoiCategory>> _getPoiCategoriesOrEmpty() async {
    try {
      final models = await getPoiCategories();
      return models.map((model) => model.toEntity()).toList(growable: false);
    } on Object {
      return const [];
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
          'routeMode': RouteMode.fromPreference(routeMode).code,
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

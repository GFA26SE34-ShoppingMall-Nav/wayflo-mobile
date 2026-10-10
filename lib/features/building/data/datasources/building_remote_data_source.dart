import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_floor_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_poi_search_result.dart';

class BuildingRemoteDataSource {
  const BuildingRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<BuildingFloorModel>> getCurrentMapFloors(
    String buildingId,
  ) async {
    try {
      final response = await _dio.get<Object?>(
        ApiConstants.buildingCurrentMap(buildingId),
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw _serverError(body, 'Không thể tải danh sách tầng.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(
        body?['data'] ?? response.data,
      );
      final rawFloors = data?['floors'];
      if (rawFloors is! List) {
        throw const ServerException(
          'Dữ liệu tầng từ máy chủ không đúng định dạng.',
        );
      }
      return rawFloors
          .whereType<Map>()
          .map(
            (item) =>
                BuildingFloorModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((floor) => floor.id.isNotEmpty && floor.name.isNotEmpty)
          .toList(growable: false);
    } on DioException catch (error) {
      _throwApiException(error, 'Không thể tải danh sách tầng.');
    } on TypeError {
      throw const ServerException(
        'Dữ liệu tầng từ máy chủ không đúng định dạng.',
      );
    }
  }

  Future<List<BuildingPoiSearchResult>> searchPois({
    required String buildingId,
    required String query,
    String? floorId,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiConstants.buildingSearch(buildingId),
        queryParameters: {
          'q': query,
          'type': 'POI',
          'limit': limit,
          if (floorId != null && floorId.isNotEmpty) 'floorId': floorId,
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw _serverError(body, 'Không thể tìm địa điểm trong tòa nhà.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(
        body?['data'] ?? response.data,
      );
      final rawResults = data?['results'];
      if (rawResults is! List) {
        throw const ServerException(
          'Kết quả tìm kiếm từ máy chủ không đúng định dạng.',
        );
      }
      return rawResults
          .whereType<Map>()
          .map(
            (item) => BuildingPoiSearchResult.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((poi) => poi.id.isNotEmpty && poi.name.isNotEmpty)
          .toList(growable: false);
    } on DioException catch (error) {
      _throwApiException(error, 'Không thể tìm địa điểm trong tòa nhà.');
    } on TypeError {
      throw const ServerException(
        'Kết quả tìm kiếm từ máy chủ không đúng định dạng.',
      );
    }
  }

  Never _throwApiException(DioException error, String fallbackMessage) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      throw const NetworkException();
    }
    throw ApiErrorResponseMapper.toException(
      error.response?.data,
      statusCode: error.response?.statusCode,
      fallbackMessage: fallbackMessage,
    );
  }

  ServerException _serverError(Map<String, dynamic>? body, String fallback) {
    final error = body?['error'];
    final message = error is Map
        ? error['message']?.toString()
        : body?['message']?.toString();
    return ServerException(
      message?.trim().isNotEmpty == true ? message! : fallback,
    );
  }

  Future<List<BuildingModel>> getBuildings() async {
    try {
      final buildings = <BuildingModel>[];
      var page = 0;
      var hasMore = true;
      while (hasMore) {
        final response = await _dio.get<Object?>(
          '${ApiConstants.buildings}/search',
          queryParameters: {'page': page, 'size': 100},
        );
        final body = ApiResponseDecoder.tryDecodeMap(response.data);

        if (body?['success'] == false) {
          final error = body?['error'];
          final message = error is Map
              ? error['message']?.toString()
              : body?['message']?.toString();
          throw ServerException(
            message?.trim().isNotEmpty == true
                ? message!
                : 'Không thể tải danh sách tòa nhà.',
          );
        }

        Object? data = body?['data'] ?? body?['buildings'] ?? response.data;
        hasMore = data is Map && data['last'] == false;
        if (data is Map) {
          data =
              data['content'] ??
              data['buildings'] ??
              data['items'] ??
              data['results'];
        }
        if (data is! List) {
          throw const ServerException(
            'Danh sách tòa nhà từ máy chủ không đúng định dạng.',
          );
        }

        if (hasMore && data.isEmpty) {
          throw const ServerException(
            'Danh sách tòa nhà phân trang không hợp lệ.',
          );
        }
        buildings.addAll(
          data
              .whereType<Map>()
              .map(
                (item) =>
                    BuildingModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .where(
                (building) =>
                    building.id.isNotEmpty &&
                    building.name.isNotEmpty &&
                    building.hasCoordinates &&
                    building.latitude! >= -90 &&
                    building.latitude! <= 90 &&
                    building.longitude! >= -180 &&
                    building.longitude! <= 180,
              )
              .toList(growable: false),
        );
        page++;
      }
      return {
        for (final building in buildings) building.id: building,
      }.values.toList();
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
        fallbackMessage: 'Không thể tải danh sách tòa nhà.',
      );
    } on TypeError {
      throw const ServerException(
        'Dữ liệu tòa nhà từ máy chủ không đúng định dạng.',
      );
    }
  }
}

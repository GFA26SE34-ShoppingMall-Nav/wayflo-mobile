import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_floor_model.dart';

class BuildingRemoteDataSource {
  const BuildingRemoteDataSource(this._dio);

  final Dio _dio;

  Future<BuildingModel> getBuilding(String buildingId) async {
    try {
      final response = await _dio.get<Object?>(
        '${ApiConstants.buildings}/$buildingId',
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw _serverError(body, 'Không thể tải thông tin tòa nhà.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(
        body?['data'] ?? response.data,
      );
      if (data == null) {
        throw const ServerException('Thông tin tòa nhà không hợp lệ.');
      }
      return BuildingModel.fromJson(data);
    } on DioException catch (error) {
      _throwApiException(error, 'Không thể tải thông tin tòa nhà.');
    }
  }

  /// Exactly one page. Callers decide when to request the next page.
  Future<BuildingPage> getBuildingsPage({int page = 0, int size = 20}) async {
    try {
      final response = await _dio.get<Object?>(
        ApiConstants.buildings,
        queryParameters: {'page': page, 'size': size},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw _serverError(body, 'Không thể tải danh sách tòa nhà.');
      }
      final data = body?['data'] ?? response.data;
      final raw = data is Map ? data['content'] ?? data['items'] : data;
      if (raw is! List) {
        throw const ServerException('Danh sách tòa nhà không hợp lệ.');
      }
      return BuildingPage(
        raw
            .whereType<Map>()
            .map((r) => BuildingModel.fromJson(Map<String, dynamic>.from(r)))
            .where((b) => b.id.isNotEmpty && b.name.isNotEmpty)
            .toList(),
        data is Map && data['last'] == false && raw.isNotEmpty,
      );
    } on DioException catch (error) {
      _throwApiException(error, 'Không thể tải danh sách tòa nhà.');
    }
  }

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
          ApiConstants.buildings,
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

class BuildingPage {
  const BuildingPage(this.items, this.hasMore);
  final List<BuildingModel> items;
  final bool hasMore;
}

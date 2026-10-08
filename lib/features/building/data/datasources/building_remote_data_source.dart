import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';

class BuildingRemoteDataSource {
  const BuildingRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<BuildingModel>> getBuildings() async {
    try {
      final response = await _dio.get<Object?>(ApiConstants.buildings);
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
      if (data is Map) {
        data = data['buildings'] ?? data['items'] ?? data['results'];
      }
      if (data is! List) {
        throw const ServerException(
          'Danh sách tòa nhà từ máy chủ không đúng định dạng.',
        );
      }

      return data
          .whereType<Map>()
          .map(
            (item) => BuildingModel.fromJson(Map<String, dynamic>.from(item)),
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
        fallbackMessage: 'Không thể tải danh sách tòa nhà.',
      );
    } on TypeError {
      throw const ServerException(
        'Dữ liệu tòa nhà từ máy chủ không đúng định dạng.',
      );
    }
  }
}

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

enum NavigationEnd {
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const NavigationEnd(this.wire);
  final String wire;
}

abstract class NavigationLogSource {
  Future<String?> start(
    String buildingId, {
    required RouteEndpoint from,
    required String destinationPoiId,
    required RouteMode mode,
    double? distanceM,
    int? durationS,
    String? recommendationId,
    String? routeToken,
  });

  Future<void> end(String navigationLogId, NavigationEnd how);
}

class ApiNavigationLogSource implements NavigationLogSource {
  const ApiNavigationLogSource(this._dio);

  final Dio _dio;

  @override
  Future<String?> start(
    String buildingId, {
    required RouteEndpoint from,
    required String destinationPoiId,
    required RouteMode mode,
    double? distanceM,
    int? durationS,
    String? recommendationId,
    String? routeToken,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '${ApiConstants.buildings}/${Uri.encodeComponent(buildingId)}/navigation-logs',
        data: {
          'routeToken': ?routeToken,
          'from': from.toJson(),
          'destinationPoiId': destinationPoiId,
          'mode': mode.code,
          'distanceM': ?distanceM,
          'durationS': ?durationS,
          'recommendationId': ?recommendationId,
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true) return null;
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      final id = data?['navigationLogId']?.toString();
      return id == null || id.isEmpty ? null : id;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> end(String navigationLogId, NavigationEnd how) async {
    try {
      await _dio.patch<Object?>(
        '/api/v1/navigation-logs/${Uri.encodeComponent(navigationLogId)}',
        data: {'status': how.wire},
      );
    } on Object catch (_) {}
  }
}

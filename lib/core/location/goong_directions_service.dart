import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/constants/goong_config.dart';

class RouteInfo {
  final String distanceText;
  final String durationText;
  final int distanceMeters;
  final int durationSeconds;
  final List<LatLng> points;

  const RouteInfo({
    required this.distanceText,
    required this.durationText,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
  });
}

class GoongDirectionsService {
  final Dio _dio;

  GoongDirectionsService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                },
              ),
            );

  static String get _effectiveApiKey {
    if (GoongConfig.hasApiKey) return GoongConfig.apiKey;
    if (GoongConfig.hasMaptilesKey) return GoongConfig.maptilesKey;
    return 'zZn07byDKqPfZRH6SMJOh6Q19K9Z1SNshfuWN0EL';
  }

  Future<RouteInfo?> getDirections({
    required LatLng origin,
    required LatLng destination,
    String vehicle = 'car',
  }) async {
    final apiKey = _effectiveApiKey;
    if (apiKey.trim().isEmpty) return null;

    try {
      final response = await _dio.get<dynamic>(
        'https://rsapi.goong.io/Direction',
        queryParameters: {
          'origin': '${origin.latitude},${origin.longitude}',
          'destination': '${destination.latitude},${destination.longitude}',
          'vehicle': vehicle,
          'api_key': apiKey,
        },
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
          },
        ),
      );

      final Map<String, dynamic> data;
      if (response.data is Map<String, dynamic>) {
        data = response.data as Map<String, dynamic>;
      } else if (response.data is String) {
        data = jsonDecode(response.data as String) as Map<String, dynamic>;
      } else {
        return null;
      }

      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final overviewPolyline =
          route['overview_polyline'] as Map<String, dynamic>?;
      final polylinePoints = overviewPolyline?['points'] as String?;

      if (polylinePoints == null || polylinePoints.isEmpty) return null;

      final legs = route['legs'] as List<dynamic>?;
      String distanceText = '';
      String durationText = '';
      int distanceMeters = 0;
      int durationSeconds = 0;

      if (legs != null && legs.isNotEmpty) {
        final leg = legs.first as Map<String, dynamic>;
        final distanceObj = leg['distance'] as Map<String, dynamic>?;
        final durationObj = leg['duration'] as Map<String, dynamic>?;

        distanceText = distanceObj?['text'] as String? ?? '';
        durationText = durationObj?['text'] as String? ?? '';
        distanceMeters = (distanceObj?['value'] as num?)?.toInt() ?? 0;
        durationSeconds = (durationObj?['value'] as num?)?.toInt() ?? 0;
      }

      final points = _decodePolyline(polylinePoints);

      return RouteInfo(
        distanceText: distanceText,
        durationText: durationText,
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
        points: points,
      );
    } catch (_) {
      return null;
    }
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    final int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }
}

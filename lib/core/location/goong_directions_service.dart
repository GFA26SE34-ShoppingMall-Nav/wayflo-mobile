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
  final List<OutdoorRouteStep> steps;

  const RouteInfo({
    required this.distanceText,
    required this.durationText,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
    this.steps = const [],
  });
}

class OutdoorRouteStep {
  const OutdoorRouteStep({
    required this.instruction,
    required this.maneuver,
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });
  final String instruction, maneuver;
  final List<LatLng> points;
  final int distanceMeters, durationSeconds;
}

class GoongDirectionsService {
  final Dio _dio;

  GoongDirectionsService({Dio? dio})
    : _dio =
          dio ??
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
    // V2 contains street-level maneuvers. Keep an overview fallback when V2
    // is unavailable; the UI must not invent instructions from a polyline.
    final detailed = await _request(
      origin,
      destination,
      vehicle,
      '/v2/direction',
    );
    if (detailed != null) return detailed;
    return _request(origin, destination, vehicle, '/Direction');
  }

  Future<RouteInfo?> _request(
    LatLng origin,
    LatLng destination,
    String vehicle,
    String path,
  ) async {
    final apiKey = _effectiveApiKey;
    if (apiKey.trim().isEmpty) return null;

    try {
      final response = await _dio.get<dynamic>(
        'https://rsapi.goong.io$path',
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

      return parseRoute(
        route,
        distanceText: distanceText,
        durationText: durationText,
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
      );
    } catch (_) {
      return null;
    }
  }

  /// Also used by contract tests; rejects incomplete step sequences rather
  /// than silently skipping a turn and giving a misleading next instruction.
  static RouteInfo parseRoute(
    Map<String, dynamic> route, {
    required String distanceText,
    required String durationText,
    required int distanceMeters,
    required int durationSeconds,
  }) {
    final steps = <OutdoorRouteStep>[];
    var complete = true;
    final legs = route['legs'] as List? ?? const [];
    for (final leg in legs) {
      final rawSteps = leg['steps'] as List? ?? const [];
      if (rawSteps.isEmpty) complete = false;
      for (final step in rawSteps) {
        try {
          final instruction = (step['html_instructions']?.toString() ?? '')
              .replaceAll(RegExp(r'<[^>]*>'), ' ')
              .replaceAll('&nbsp;', ' ')
              .replaceAll('&amp;', '&')
              .replaceAll('&lt;', '<')
              .replaceAll('&gt;', '>')
              .replaceAll('&quot;', '"')
              .replaceAll('&#39;', "'")
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          final geometry = _decodePolyline(
            step['polyline']['points'] as String,
          );
          final distance = (step['distance']['value'] as num).toInt();
          final duration = (step['duration']['value'] as num).toInt();
          // Goong's terminal "arrived" step may contain a single point.
          // Arrival itself is confirmed by fresh GPS, not this zero-length step.
          if (identical(step, rawSteps.last) &&
              distance == 0 &&
              duration == 0 &&
              (instruction.toLowerCase().contains('đến điểm') ||
                  instruction.toLowerCase().contains('arriv'))) {
            continue;
          }
          if (instruction.isEmpty ||
              geometry.length < 2 ||
              distance < 0 ||
              duration < 0) {
            complete = false;
            continue;
          }
          steps.add(
            OutdoorRouteStep(
              instruction: instruction,
              maneuver: step['maneuver']?.toString() ?? '',
              points: geometry,
              distanceMeters: distance,
              durationSeconds: duration,
            ),
          );
        } catch (_) {
          complete = false;
        }
      }
    }
    return RouteInfo(
      distanceText: distanceText,
      durationText: durationText,
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      points: _decodePolyline(route['overview_polyline']['points'] as String),
      steps: complete ? List.unmodifiable(steps) : const [],
    );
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

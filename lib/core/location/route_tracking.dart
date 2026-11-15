import 'dart:math' as math;

import 'package:maplibre_gl/maplibre_gl.dart';

/// Foreground rerouting policy. No snapping or replacement of the device fix.
class RouteTracking {
  int _offRouteFixes = 0;
  DateTime? _lastFix;
  DateTime? _lastAttempt;

  void reset() {
    _offRouteFixes = 0;
    _lastFix = null;
    _lastAttempt = null;
  }

  bool shouldReroute({
    required LatLng position,
    required double accuracy,
    required DateTime timestamp,
    required DateTime now,
    required List<LatLng> route,
  }) {
    final age = now.difference(timestamp);
    if (!accuracy.isFinite ||
        accuracy <= 0 ||
        accuracy > 50 ||
        age.isNegative ||
        age > const Duration(seconds: 10) ||
        !position.latitude.isFinite ||
        !position.longitude.isFinite ||
        position.latitude.abs() > 90 ||
        position.longitude.abs() > 180 ||
        route.length < 2) {
      _offRouteFixes = 0;
      return false;
    }
    if (_lastFix != null &&
        timestamp.difference(_lastFix!) < const Duration(seconds: 2)) {
      return false;
    }
    if (_lastFix != null &&
        timestamp.difference(_lastFix!) > const Duration(seconds: 10)) {
      _offRouteFixes = 0;
    }
    _lastFix = timestamp;
    if (distanceToRoute(position, route) <= math.max(60, accuracy * 2)) {
      _offRouteFixes = 0;
      return false;
    }
    _offRouteFixes++;
    if (_offRouteFixes < 3 ||
        (_lastAttempt != null &&
            now.difference(_lastAttempt!) < const Duration(seconds: 20))) {
      return false;
    }
    _lastAttempt = now;
    _offRouteFixes = 0;
    return true;
  }

  /// Distance to line segments, not just vertices (which may be far apart).
  static double distanceToRoute(LatLng position, List<LatLng> route) {
    const metersPerDegree = 111195.0;
    final longitudeScale =
        metersPerDegree * math.cos(position.latitude * math.pi / 180);
    var nearest = double.infinity;
    for (var i = 1; i < route.length; i++) {
      final ax = (route[i - 1].longitude - position.longitude) * longitudeScale;
      final ay = (route[i - 1].latitude - position.latitude) * metersPerDegree;
      final bx = (route[i].longitude - position.longitude) * longitudeScale;
      final by = (route[i].latitude - position.latitude) * metersPerDegree;
      final dx = bx - ax;
      final dy = by - ay;
      final lengthSquared = dx * dx + dy * dy;
      final t = lengthSquared == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / lengthSquared).clamp(0.0, 1.0);
      final x = ax + t * dx;
      final y = ay + t * dy;
      nearest = math.min(nearest, math.sqrt(x * x + y * y));
    }
    return nearest;
  }
}

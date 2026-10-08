import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';

void main() {
  group('GoongDirectionsService', () {
    test('RouteInfo model holds properties correctly', () {
      const route = RouteInfo(
        distanceText: '1.5 km',
        durationText: '5 phút',
        distanceMeters: 1500,
        durationSeconds: 300,
        points: [
          LatLng(38.5, -120.2),
          LatLng(40.7, -120.95),
        ],
      );

      expect(route.distanceText, equals('1.5 km'));
      expect(route.durationText, equals('5 phút'));
      expect(route.points.length, equals(2));
      expect(route.points.first.latitude, equals(38.5));
    });
  });
}

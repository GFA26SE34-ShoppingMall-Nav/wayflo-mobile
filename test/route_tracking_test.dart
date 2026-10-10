import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/route_tracking.dart';

void main() {
  const route = [LatLng(10, 106), LatLng(10, 106.02)];
  const onRoute = LatLng(10, 106.01);
  const offRoute = LatLng(10.002, 106.01);
  final start = DateTime(2026, 10, 10);

  test('Measures distance to segment, not only sparse route vertices', () {
    expect(RouteTracking.distanceToRoute(onRoute, route), closeTo(0, 0.1));
    expect(RouteTracking.distanceToRoute(offRoute, route), closeTo(222.39, 1));
    expect(RouteTracking.distanceToRoute(onRoute, [onRoute, onRoute]), 0);
  });

  test('Three independent accurate off-route fixes trigger with cooldown', () {
    final tracking = RouteTracking();
    bool update(int seconds) => tracking.shouldReroute(
      position: offRoute,
      accuracy: 20,
      timestamp: start.add(Duration(seconds: seconds)),
      now: start.add(Duration(seconds: seconds)),
      route: route,
    );
    expect(update(0), isFalse);
    expect(update(0), isFalse);
    expect(update(2), isFalse);
    expect(update(4), isTrue);
    expect(update(6), isFalse);
    expect(update(8), isFalse);
    expect(update(10), isFalse);
    expect(update(12), isFalse);
    expect(update(14), isFalse);
    expect(update(16), isFalse);
    expect(update(18), isFalse);
    expect(update(20), isFalse);
    expect(update(22), isFalse);
    expect(update(24), isTrue);
    tracking.reset();
    expect(update(26), isFalse);
  });

  test('Poor, stale and future fixes never trigger rerouting', () {
    final tracking = RouteTracking();
    for (var i = 0; i < 8; i++) {
      final now = start.add(Duration(seconds: i * 2));
      expect(
        tracking.shouldReroute(
          position: offRoute,
          accuracy: 100,
          timestamp: now,
          now: now,
          route: route,
        ),
        isFalse,
      );
      expect(
        tracking.shouldReroute(
          position: offRoute,
          accuracy: 20,
          timestamp: now.subtract(const Duration(minutes: 1)),
          now: now,
          route: route,
        ),
        isFalse,
      );
      expect(
        tracking.shouldReroute(
          position: offRoute,
          accuracy: 20,
          timestamp: now.add(const Duration(seconds: 1)),
          now: now,
          route: route,
        ),
        isFalse,
      );
    }
  });

  test('Returning to route clears consecutive deviation count', () {
    final tracking = RouteTracking();
    bool update(int seconds, LatLng point) {
      final now = start.add(Duration(seconds: seconds));
      return tracking.shouldReroute(
        position: point,
        accuracy: 20,
        timestamp: now,
        now: now,
        route: route,
      );
    }

    expect(update(0, offRoute), isFalse);
    expect(update(2, offRoute), isFalse);
    expect(update(4, onRoute), isFalse);
    expect(update(6, offRoute), isFalse);
    expect(update(8, offRoute), isFalse);
    expect(update(10, offRoute), isTrue);
  });
}

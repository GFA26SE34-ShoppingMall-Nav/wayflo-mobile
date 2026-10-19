import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/outdoor_guidance.dart';

const a = LatLng(10, 106), b = LatLng(10.001, 106), c = LatLng(10.001, 106.001);
RouteInfo fixture() => const RouteInfo(
  distanceText: '220 m',
  durationText: '2 phút',
  distanceMeters: 220,
  durationSeconds: 120,
  points: [a, b, c],
  steps: [
    OutdoorRouteStep(
      instruction: 'Bắt đầu đi từ Đường A',
      maneuver: 'right',
      points: [a, b],
      distanceMeters: 111,
      durationSeconds: 60,
    ),
    OutdoorRouteStep(
      instruction: 'Rẽ phải vào Đường B',
      maneuver: 'right',
      points: [b, c],
      distanceMeters: 109,
      durationSeconds: 60,
    ),
  ],
);

void main() {
  final now = DateTime.utc(2026, 10, 19);
  void fix(
    OutdoorGuidance g,
    LatLng point,
    int seconds, {
    double accuracy = 5,
  }) {
    final time = now.add(Duration(seconds: seconds));
    g.update(position: point, accuracy: accuracy, timestamp: time, now: time);
  }

  test(
    'GPS advances distance and selects upcoming turn, not completed turn',
    () {
      final g = OutdoorGuidance(fixture());
      fix(g, a, 0);
      expect(g.progress!.instruction, 'Rẽ phải vào Đường B');
      expect(g.progress!.toManeuverMeters, closeTo(111, 1));
      fix(g, const LatLng(10.0005, 106), 5);
      expect(g.progress!.toManeuverMeters, closeTo(55.5, 1));
      expect(g.progress!.remainingMeters, closeTo(164.5, 1));
      expect(g.progress!.remainingSeconds, closeTo(90, 1));
      fix(g, b, 10);
      expect(g.progress!.stepIndex, 1);
      expect(g.progress!.instruction, 'Tiếp tục đến điểm kết thúc tuyến');
    },
  );
  test('time alone cannot advance steps and stale GPS hides guidance', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    final meters = g.progress!.remainingMeters;
    g.expire(now.add(const Duration(seconds: 11)));
    expect(g.state, OutdoorFixState.weak);
    expect(g.progress!.remainingMeters, meters);
  });
  test('weak, stale, future and out of order fixes cannot move progress', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    fix(g, b, 2, accuracy: 100);
    expect(g.state, OutdoorFixState.weak);
    expect(g.progress!.stepIndex, 0);
    g.update(
      position: c,
      accuracy: 5,
      timestamp: now.subtract(const Duration(seconds: 20)),
      now: now,
    );
    expect(g.progress!.stepIndex, 0);
    fix(g, const LatLng(10.0002, 106), 3);
    expect(g.state, OutdoorFixState.tracking);
  });
  test('off route location suppresses instruction without advancing', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    fix(g, const LatLng(10.0002, 106.0006), 5);
    expect(g.state, OutdoorFixState.offRoute);
    expect(g.progress!.stepIndex, 0);
  });
  test('GPS teleport cannot jump to future route', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    fix(g, c, 1);
    expect(g.state, OutdoorFixState.weak);
    expect(g.progress!.stepIndex, 0);
  });
  test('arrival needs two precise endpoint fixes and final route progress', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    fix(g, b, 10);
    fix(g, c, 20);
    expect(g.state, OutdoorFixState.tracking);
    fix(g, c, 22);
    expect(g.state, OutdoorFixState.arrived);
    expect(g.progress!.remainingMeters, 0);
    expect(g.progress!.remainingSeconds, 0);
  });
  test('bad GPS interrupts arrival confirmation', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    fix(g, b, 10);
    fix(g, c, 20);
    fix(g, c, 21, accuracy: 80);
    fix(g, c, 22);
    expect(g.state, OutdoorFixState.tracking);
  });
  test('resume waits for a new valid GPS fix', () {
    final g = OutdoorGuidance(fixture());
    fix(g, a, 0);
    g.suspend();
    expect(g.state, OutdoorFixState.waiting);
    fix(g, a, 5);
    expect(g.state, OutdoorFixState.tracking);
  });
  test('return route crossing cannot skip ahead near origin', () {
    final g = OutdoorGuidance(
      const RouteInfo(
        distanceText: '2 km',
        durationText: '5 phút',
        distanceMeters: 2000,
        durationSeconds: 300,
        points: [a, LatLng(10.01, 106), a],
        steps: [
          OutdoorRouteStep(
            instruction: 'Đi thẳng',
            maneuver: 'straight',
            points: [a, LatLng(10.01, 106)],
            distanceMeters: 1112,
            durationSeconds: 150,
          ),
          OutdoorRouteStep(
            instruction: 'Quay đầu',
            maneuver: 'uturn',
            points: [LatLng(10.01, 106), a],
            distanceMeters: 1112,
            durationSeconds: 150,
          ),
        ],
      ),
    );
    fix(g, a, 0);
    expect(g.progress!.stepIndex, 0);
    expect(g.state, OutdoorFixState.tracking);
    expect(g.progress!.remainingMeters, greaterThan(2000));
  });
  test('no steps is overview only', () {
    final g = OutdoorGuidance(
      const RouteInfo(
        distanceText: '',
        durationText: '',
        distanceMeters: 0,
        durationSeconds: 0,
        points: [a, b],
      ),
    );
    fix(g, a, 0);
    expect(g.available, false);
    expect(g.progress, isNull);
  });
  test('display rounds distance and marks duration as estimate in caller', () {
    expect(outdoorDistance(181), '190 m');
    expect(outdoorDistance(166630), '166,6 km');
    expect(outdoorDuration(15180), '4 giờ 13 phút');
    expect(outdoorDuration(0), 'Đã đến nơi');
  });
}

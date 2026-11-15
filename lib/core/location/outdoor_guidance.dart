import 'dart:math' as math;
import 'package:maplibre_gl/maplibre_gl.dart';
import 'goong_directions_service.dart';

enum OutdoorFixState { waiting, tracking, weak, offRoute, arrived }

class OutdoorGuidanceProgress {
  const OutdoorGuidanceProgress({
    required this.stepIndex,
    required this.instruction,
    required this.maneuver,
    required this.toManeuverMeters,
    required this.remainingMeters,
    required this.remainingSeconds,
  });
  final int stepIndex;
  final String instruction, maneuver;
  final double toManeuverMeters, remainingMeters, remainingSeconds;
}

/// Foreground GPS-driven navigation. No timer-based step advancement and no
/// API requests per fix. Progress matching is bounded so intersections and
/// parallel return roads cannot jump to a distant future step.
class OutdoorGuidance {
  OutdoorGuidance(this.route) {
    var distance = 0.0;
    for (var s = 0; s < route.steps.length; s++) {
      final points = route.steps[s].points;
      final start = distance;
      for (var i = 1; i < points.length; i++) {
        final length = metersBetween(points[i - 1], points[i]);
        if (length > .01) {
          _segments.add(
            _Segment(points[i - 1], points[i], distance, length, s),
          );
          distance += length;
        }
      }
      _starts.add(start);
      _ends.add(distance);
    }
  }
  final RouteInfo route;
  final _segments = <_Segment>[];
  final _starts = <double>[], _ends = <double>[];
  DateTime? _lastAccepted, _lastSeen;
  LatLng? _lastPosition;
  double _along = 0;
  int _arrivalFixes = 0;
  OutdoorFixState state = OutdoorFixState.waiting;
  OutdoorGuidanceProgress? progress;
  bool get available => route.steps.isNotEmpty && _segments.isNotEmpty;

  bool get hasFreshFix => _lastAccepted != null;

  void expire(DateTime now) {
    if (state == OutdoorFixState.arrived) return;
    if (_lastAccepted != null &&
        now.difference(_lastAccepted!) > const Duration(seconds: 10)) {
      state = OutdoorFixState.weak;
    }
  }

  void suspend() {
    if (state != OutdoorFixState.arrived) state = OutdoorFixState.waiting;
    _arrivalFixes = 0;
  }

  void update({
    required LatLng position,
    required double accuracy,
    required DateTime timestamp,
    required DateTime now,
  }) {
    if (!available || state == OutdoorFixState.arrived) return;
    if (_lastSeen != null && !timestamp.isAfter(_lastSeen!)) return;
    final age = now.difference(timestamp);
    if (!accuracy.isFinite ||
        accuracy <= 0 ||
        accuracy > 40 ||
        age.isNegative ||
        age > const Duration(seconds: 10) ||
        !position.latitude.isFinite ||
        !position.longitude.isFinite ||
        position.latitude.abs() > 90 ||
        position.longitude.abs() > 180) {
      state = OutdoorFixState.weak;
      _arrivalFixes = 0;
      return;
    }
    _lastSeen = timestamp;
    final elapsed = _lastAccepted == null
        ? 0.0
        : timestamp.difference(_lastAccepted!).inMilliseconds / 1000;
    if (_lastPosition != null &&
        metersBetween(_lastPosition!, position) >
            math.max(80, elapsed * 55 + accuracy)) {
      state = OutdoorFixState.weak;
      _arrivalFixes = 0;
      return;
    }
    final forward = _lastAccepted == null
        ? 150.0
        : math.max(65.0, elapsed * 55);
    var bestDistance = double.infinity;
    double? matched;
    for (final segment in _segments) {
      if (segment.start + segment.length < _along - 40 ||
          segment.start > _along + forward) {
        continue;
      }
      final projection = segment.project(position);
      final along = segment.start + segment.length * projection.$1;
      if (along > _along + forward || along < _along - 40) continue;
      if (projection.$2 < bestDistance) {
        bestDistance = projection.$2;
        matched = along;
      }
    }
    if (matched == null || bestDistance > math.max(30, accuracy * 1.5)) {
      state = OutdoorFixState.offRoute;
      _arrivalFixes = 0;
      return;
    }
    _lastAccepted = timestamp;
    _lastPosition = position;
    _along = math.max(_along, matched);
    var index = _ends.indexWhere((end) => _along < end - 2);
    if (index < 0) index = route.steps.length - 1;
    final step = route.steps[index];
    final length = _ends[index] - _starts[index];
    final fraction = length <= 0
        ? 0.0
        : ((_ends[index] - _along) / length).clamp(0.0, 1.0);
    var meters = step.distanceMeters * fraction;
    var seconds = step.durationSeconds * fraction;
    for (var i = index + 1; i < route.steps.length; i++) {
      meters += route.steps[i].distanceMeters;
      seconds += route.steps[i].durationSeconds;
    }
    final nearEnd =
        _ends.last - _along <= 30 &&
        accuracy <= 20 &&
        metersBetween(position, route.steps.last.points.last) <= 20;
    _arrivalFixes = nearEnd ? _arrivalFixes + 1 : 0;
    state = _arrivalFixes >= 2
        ? OutdoorFixState.arrived
        : OutdoorFixState.tracking;
    // A step's instruction describes its START. Show the following maneuver
    // while travelling along this segment, not the turn already completed.
    final next = index + 1 < route.steps.length ? route.steps[index + 1] : null;
    progress = OutdoorGuidanceProgress(
      stepIndex: index,
      instruction: state == OutdoorFixState.arrived
          ? 'Bạn đã đến điểm kết thúc tuyến'
          : next?.instruction ?? 'Tiếp tục đến điểm kết thúc tuyến',
      maneuver: state == OutdoorFixState.arrived
          ? 'arrive'
          : next?.maneuver ?? 'straight',
      toManeuverMeters: state == OutdoorFixState.arrived
          ? 0
          : step.distanceMeters * fraction,
      remainingMeters: state == OutdoorFixState.arrived ? 0 : meters,
      remainingSeconds: state == OutdoorFixState.arrived ? 0 : seconds,
    );
  }

  static double metersBetween(LatLng a, LatLng b) {
    final lat = (a.latitude + b.latitude) * math.pi / 360;
    final x = (b.longitude - a.longitude) * math.cos(lat);
    final y = b.latitude - a.latitude;
    return math.sqrt(x * x + y * y) * 111195;
  }
}

class _Segment {
  const _Segment(this.a, this.b, this.start, this.length, this.step);
  final LatLng a, b;
  final double start, length;
  final int step;
  (double, double) project(LatLng p) {
    final scale = math.cos(p.latitude * math.pi / 180);
    final ax = (a.longitude - p.longitude) * scale * 111195;
    final ay = (a.latitude - p.latitude) * 111195;
    final dx = (b.longitude - a.longitude) * scale * 111195;
    final dy = (b.latitude - a.latitude) * 111195;
    final square = dx * dx + dy * dy;
    final t = square == 0
        ? 0.0
        : (-(ax * dx + ay * dy) / square).clamp(0.0, 1.0);
    return (t, math.sqrt(math.pow(ax + t * dx, 2) + math.pow(ay + t * dy, 2)));
  }
}

String outdoorDistance(double meters) => meters >= 1000
    ? '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'
    : '${(meters / 10).ceil() * 10} m';

String outdoorDuration(double seconds) {
  final minutes = (seconds / 60).ceil();
  if (minutes == 0) return 'Đã đến nơi';
  if (minutes < 60) return '$minutes phút';
  return '${minutes ~/ 60} giờ${minutes % 60 == 0 ? '' : ' ${minutes % 60} phút'}';
}

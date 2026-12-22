import 'package:wayflo_mobile/core/errors/route_notice.dart';

enum RouteMode {
  fastest(
    'FASTEST',
    'Nhanh nhất',
    'Đi mọi loại thang',
    'Không có đường tới đây.',
  ),
  escalator(
    'ESCALATOR',
    'Thang cuốn',
    'Chỉ đi thang cuốn',
    'Không có đường chỉ đi thang cuốn tới đây.',
  ),
  elevator(
    'ELEVATOR',
    'Thang máy',
    'Chỉ đi thang máy, hợp với xe lăn, xe đẩy',
    'Không có đường chỉ dùng thang máy tới đây.',
  );

  const RouteMode(this.code, this.label, this.hint, this.noRoute);

  final String code;
  final String label;
  final String hint;
  final String noRoute;

  static RouteMode? fromCode(String? code) {
    final wanted = switch (code?.toUpperCase()) {
      'AVOID_STAIRS' => 'ESCALATOR',
      'ACCESSIBLE' => 'ELEVATOR',
      final other => other,
    };
    for (final mode in values) {
      if (mode.code == wanted) return mode;
    }
    return null;
  }

  static RouteMode fromPreference(String? code) => fromCode(code) ?? fastest;

  static Set<RouteMode>? availableIn(Object? raw) {
    if (raw is! List || raw.isEmpty) return null;
    return {
      for (final option in raw.whereType<Map>())
        if (option['available'] == true) ?fromCode(option['mode']?.toString()),
    };
  }
}

sealed class RouteEndpoint {
  const RouteEndpoint();

  Map<String, dynamic> toJson();
}

final class PoiEndpoint extends RouteEndpoint {
  const PoiEndpoint(this.poiId);

  final String poiId;

  @override
  Map<String, dynamic> toJson() => {'poiId': poiId};
}

final class SpaceEndpoint extends RouteEndpoint {
  const SpaceEndpoint(this.spaceId);

  final String spaceId;

  @override
  Map<String, dynamic> toJson() => {'spaceId': spaceId};
}

final class ConnectorStopEndpoint extends RouteEndpoint {
  const ConnectorStopEndpoint(this.connectorStopId);

  final String connectorStopId;

  @override
  Map<String, dynamic> toJson() => {'connectorStopId': connectorStopId};
}

final class KioskEndpoint extends RouteEndpoint {
  const KioskEndpoint(this.kioskId);

  final String kioskId;

  @override
  Map<String, dynamic> toJson() => {'kioskId': kioskId};
}

final class PointEndpoint extends RouteEndpoint {
  const PointEndpoint({
    required this.floorId,
    required this.x,
    required this.y,
  });

  final String floorId;
  final double x;
  final double y;

  @override
  Map<String, dynamic> toJson() => {
    'point': {'floorId': floorId, 'x': x, 'y': y},
  };
}

class RouteLeg {
  const RouteLeg({
    required this.floorId,
    required this.distanceM,
    required this.coordinates,
  });

  final String floorId;
  final double distanceM;
  final List<List<double>> coordinates;

  factory RouteLeg.fromJson(Map<String, dynamic> json) {
    final points = <List<double>>[];
    final raw = json['coordinates'];
    if (raw is List) {
      for (final point in raw) {
        if (point is List && point.length >= 2) {
          points.add([
            (point[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ]);
        }
      }
    }
    return RouteLeg(
      floorId: json['floorId']?.toString() ?? '',
      distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0,
      coordinates: points,
    );
  }
}

class RouteTransition {
  const RouteTransition({
    required this.type,
    required this.fromFloorId,
    required this.toFloorId,
    required this.afterLeg,
  });

  final String type;
  final String fromFloorId;
  final String toFloorId;
  final int afterLeg;

  factory RouteTransition.fromJson(Map<String, dynamic> json) =>
      RouteTransition(
        type: json['type']?.toString() ?? '',
        fromFloorId: json['fromFloorId']?.toString() ?? '',
        toFloorId: json['toFloorId']?.toString() ?? '',
        afterLeg: (json['afterLeg'] as num?)?.toInt() ?? -1,
      );
}

enum RouteStepKind { walk, vertical, arrive }

class RouteStep {
  const RouteStep({
    required this.kind,
    required this.text,
    this.maneuver,
    this.floorId,
    this.distanceM,
    this.rideType,
    this.landmark,
    this.legIndex,
    this.fromIndex,
    this.toIndex,
    this.point,
  });

  final RouteStepKind kind;
  final String text;

  final String? maneuver;

  final String? floorId;
  final double? distanceM;

  final String? rideType;

  final String? landmark;

  final int? legIndex;
  final int? fromIndex;
  final int? toIndex;

  final List<double>? point;

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    final point = json['point'];
    return RouteStep(
      kind: switch (json['kind']) {
        'vertical' => RouteStepKind.vertical,
        'arrive' => RouteStepKind.arrive,
        _ => RouteStepKind.walk,
      },
      text: json['text']?.toString() ?? '',
      maneuver: json['maneuver']?.toString(),
      floorId: json['floorId']?.toString(),
      distanceM: (json['distanceM'] as num?)?.toDouble(),
      rideType: json['rideType']?.toString(),
      landmark: json['landmark']?.toString(),
      legIndex: (json['legIndex'] as num?)?.toInt(),
      fromIndex: (json['fromIndex'] as num?)?.toInt(),
      toIndex: (json['toIndex'] as num?)?.toInt(),
      point: point is List && point.length >= 2
          ? [(point[0] as num).toDouble(), (point[1] as num).toDouble()]
          : null,
    );
  }
}

class RouteBlockedArea {
  const RouteBlockedArea({
    required this.blockId,
    required this.floorId,
    required this.rings,
    this.label,
    this.reason,
  });

  final String blockId;
  final String floorId;
  final String? label;
  final String? reason;
  final List<List<List<double>>> rings;

  factory RouteBlockedArea.fromJson(Map<String, dynamic> json) {
    final rings = <List<List<double>>>[];
    final raw = json['rings'];
    if (raw is List) {
      for (final ring in raw) {
        if (ring is! List) continue;
        final points = <List<double>>[
          for (final p in ring)
            if (p is List && p.length >= 2)
              [(p[0] as num).toDouble(), (p[1] as num).toDouble()],
        ];
        if (points.length >= 3) rings.add(points);
      }
    }
    return RouteBlockedArea(
      blockId: json['blockId']?.toString() ?? '',
      floorId: json['floorId']?.toString() ?? '',
      label: json['label']?.toString(),
      reason: json['reason']?.toString(),
      rings: rings,
    );
  }
}

class RouteResult {
  const RouteResult({
    required this.from,
    required this.to,
    required this.arrival,
    required this.distanceM,
    required this.durationS,
    required this.legs,
    required this.transitions,
    required this.steps,
    this.notices = const [],
    this.blockedAreas = const [],
    this.routeToken,
    this.availableModes,
  });

  final String from;
  final String to;

  final String? routeToken;

  final String arrival;
  final double distanceM;
  final int durationS;
  final List<RouteLeg> legs;
  final List<RouteTransition> transitions;
  final List<RouteStep> steps;

  final List<RouteNotice> notices;

  final List<RouteBlockedArea> blockedAreas;

  final Set<RouteMode>? availableModes;

  bool get endsBeside => arrival == 'beside';

  int? legIndexOfStep(int stepIndex) {
    if (stepIndex < 0 || stepIndex >= steps.length) return null;
    final step = steps[stepIndex];
    if (step.kind != RouteStepKind.walk) return null;
    if (step.legIndex != null) {
      return step.legIndex! >= 0 && step.legIndex! < legs.length
          ? step.legIndex
          : null;
    }
    final walkLegs = <int>[
      for (var i = 0; i < legs.length; i++)
        if (legs[i].distanceM >= 1) i,
    ];
    final ordinal = steps
        .take(stepIndex)
        .where((s) => s.kind == RouteStepKind.walk)
        .length;
    return ordinal < walkLegs.length ? walkLegs[ordinal] : null;
  }

  List<List<double>>? stepLine(int stepIndex) {
    final legIndex = legIndexOfStep(stepIndex);
    if (legIndex == null) return null;
    final points = legs[legIndex].coordinates;
    final step = steps[stepIndex];
    final from = step.fromIndex;
    final to = step.toIndex;
    if (from == null ||
        to == null ||
        from < 0 ||
        to >= points.length ||
        to <= from) {
      return points;
    }
    return points.sublist(from, to + 1);
  }

  ({String floorId, List<double> point})? stepMilestone(int index) {
    if (index < 0 || index >= steps.length) return null;
    final step = steps[index];
    var legIndex = step.legIndex ?? legIndexOfStep(index);
    String? departureFloor;
    if (step.kind == RouteStepKind.vertical) {
      final transfer = transitions
          .skip(
            steps
                .take(index)
                .where((s) => s.kind == RouteStepKind.vertical)
                .length,
          )
          .firstOrNull;
      if (transfer != null) {
        departureFloor = transfer.fromFloorId;
        legIndex ??= transfer.afterLeg >= 0 ? transfer.afterLeg : null;
      }
    }
    final floorHint = step.floorId ?? departureFloor;
    final leg = legIndex != null && legIndex >= 0 && legIndex < legs.length
        ? legs[legIndex]
        : step.kind == RouteStepKind.arrive
        ? legs
              .where((leg) => floorHint == null || leg.floorId == floorHint)
              .lastOrNull
        : legs.where((leg) => leg.floorId == floorHint).firstOrNull;
    final floorId = floorHint ?? leg?.floorId;
    final points = leg?.floorId == floorId ? leg?.coordinates : null;
    final from = step.fromIndex;
    final point =
        step.point ??
        (from != null && points != null && from >= 0 && from < points.length
            ? points[from]
            : step.kind == RouteStepKind.walk
            ? points?.firstOrNull
            : points?.lastOrNull);
    if (floorId == null ||
        floorId.isEmpty ||
        point == null ||
        point.length < 2 ||
        !point[0].isFinite ||
        !point[1].isFinite) {
      return null;
    }
    return (floorId: floorId, point: point);
  }

  List<String> get floorIds {
    final ids = <String>[];
    void add(String? id) {
      if (id != null && id.isNotEmpty && (ids.isEmpty || ids.last != id)) {
        ids.add(id);
      }
    }

    void rides(int afterLeg) {
      for (final t in transitions) {
        if (t.afterLeg == afterLeg) {
          add(t.fromFloorId);
          add(t.toFloorId);
        }
      }
    }

    rides(-1);
    for (var i = 0; i < legs.length; i++) {
      add(legs[i].floorId);
      rides(i);
    }
    return ids;
  }

  String? get singleFloorId {
    final ids = floorIds;
    return ids.length == 1 ? ids.single : null;
  }

  String get durationLabel {
    final minutes = (durationS / 60).ceil().clamp(1, 24 * 60);
    if (minutes < 60) return '$minutes phút';
    final rest = minutes % 60;
    return rest == 0
        ? '${minutes ~/ 60} giờ'
        : '${minutes ~/ 60} giờ $rest phút';
  }

  String get distanceLabel => distanceM >= 1000
      ? '${(distanceM / 1000).toStringAsFixed(1)} km'
      : '${distanceM.round()} m';

  factory RouteResult.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) read) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((m) => read(Map<String, dynamic>.from(m)))
          .toList(growable: false);
    }

    return RouteResult(
      from: json['from']?.toString() ?? '',
      to: json['to']?.toString() ?? '',
      arrival: json['arrival']?.toString() ?? 'inside',
      distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0,
      durationS: (json['durationS'] as num?)?.toInt() ?? 0,
      legs: list('legs', RouteLeg.fromJson),
      transitions: list('transitions', RouteTransition.fromJson),
      steps: list('steps', RouteStep.fromJson),
      notices: list('notices', RouteNotice.fromJson),
      blockedAreas: list('blockedAreas', RouteBlockedArea.fromJson),
      routeToken: json['routeToken']?.toString(),
      availableModes: RouteMode.availableIn(json['modes']),
    );
  }
}

import 'package:flutter/painting.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';

class IncidentLocation {
  const IncidentLocation({
    required this.buildingId,
    required this.floorId,
    required this.floorName,
    required this.x,
    required this.y,
  });

  final String buildingId, floorId, floorName;
  final double x, y;

  bool get isValid =>
      buildingId.isNotEmpty && floorId.isNotEmpty && x.isFinite && y.isFinite;
}

List<List<Offset>> incidentGeometryRings(Map<String, dynamic> geometry) {
  final coordinates = geometry['coordinates'];
  if (coordinates is! List) return const [];
  final polygons = switch (geometry['type']) {
    'Polygon' => [coordinates],
    'MultiPolygon' => coordinates,
    _ => const [],
  };
  return [
    for (final polygon in polygons)
      if (polygon is List)
        for (final ring in polygon)
          if (ring is List)
            [
              for (final point in ring)
                if (point is List &&
                    point.length >= 2 &&
                    point[0] is num &&
                    point[1] is num &&
                    (point[0] as num).isFinite &&
                    (point[1] as num).isFinite)
                  Offset(
                    (point[0] as num).toDouble(),
                    (point[1] as num).toDouble(),
                  ),
            ],
  ].where((ring) => ring.length >= 3).toList();
}

class IncidentFloorPlan {
  IncidentFloorPlan({required this.spaces, required this.structure}) {
    final points = [
      for (final space in spaces)
        ...incidentGeometryRings(space.geometry).expand((ring) => ring),
      for (final feature in [
        ...structure.solids,
        ...structure.columns,
        ...structure.openings,
      ])
        if (feature['geometry'] is Map)
          ...incidentGeometryRings(
            Map<String, dynamic>.from(feature['geometry'] as Map),
          ).expand((ring) => ring),
    ];
    if (points.isEmpty) {
      bounds = null;
      return;
    }
    var left = points.first.dx, right = left;
    var bottom = points.first.dy, top = bottom;
    for (final point in points.skip(1)) {
      if (point.dx < left) left = point.dx;
      if (point.dx > right) right = point.dx;
      if (point.dy < bottom) bottom = point.dy;
      if (point.dy > top) top = point.dy;
    }
    bounds = right > left && top > bottom
        ? Rect.fromLTRB(left, bottom, right, top)
        : null;
  }

  final List<MapSpace> spaces;
  final FloorStructure structure;
  late final Rect? bounds;

  MapSpace? spaceOfPoi(String poiId) =>
      spaces.where((space) => space.poiId == poiId).firstOrNull;
}

class IncidentPlanProjection {
  IncidentPlanProjection(this.bounds, this.size) {
    final available = Size(
      (size.width - 40).clamp(1, double.infinity),
      (size.height - 40).clamp(1, double.infinity),
    );
    final sx = available.width / bounds.width;
    final sy = available.height / bounds.height;
    scale = sx < sy ? sx : sy;
    origin = Offset(
      (size.width - bounds.width * scale) / 2,
      (size.height - bounds.height * scale) / 2,
    );
  }

  final Rect bounds;
  final Size size;
  late final double scale;
  late final Offset origin;

  Offset toCanvas(Offset point) =>
      origin +
      Offset(
        (point.dx - bounds.left) * scale,
        (bounds.bottom - point.dy) * scale,
      );
  Offset? toPlan(Offset point) {
    final value = Offset(
      bounds.left + (point.dx - origin.dx) / scale,
      bounds.bottom - (point.dy - origin.dy) / scale,
    );
    return value.dx >= bounds.left &&
            value.dx <= bounds.right &&
            value.dy >= bounds.top &&
            value.dy <= bounds.bottom
        ? value
        : null;
  }
}

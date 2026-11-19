import 'dart:math' as math;

import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

/// One floor ready to draw: its plan, its rooms, and how high it stands.
class FloorLayer {
  const FloorLayer({
    required this.floor,
    required this.structure,
    required this.spaces,
    required this.baseM,
  });

  final MapFloor floor;
  final FloorStructure structure;
  final List<MapSpace> spaces;

  /// Height of this floor's ground above the lowest drawn floor, metres.
  final double baseM;
}

/// Where the building's local frame (metres, x east, y north) is pinned on the globe.
class GeoAnchor {
  const GeoAnchor(
    this.latitude,
    this.longitude, {
    this.originX = 0,
    this.originY = 0,
  });

  final double latitude;
  final double longitude;

  /// The point of the building frame that lands on the anchor; centring keeps far-off CAD plans near the marker.
  final double originX;
  final double originY;

  /// This anchor with the origin at the middle of the floors' plans.
  GeoAnchor centredOn(List<MapFloor> floors) {
    double? minX, minY, maxX, maxY;
    for (final floor in floors) {
      final b = floor.frameBounds;
      if (b == null) continue;
      minX = math.min(minX ?? double.infinity, b[0] + floor.offsetX);
      minY = math.min(minY ?? double.infinity, b[1] + floor.offsetY);
      maxX = math.max(maxX ?? -double.infinity, b[2] + floor.offsetX);
      maxY = math.max(maxY ?? -double.infinity, b[3] + floor.offsetY);
    }
    if (minX == null) return this;
    return GeoAnchor(
      latitude,
      longitude,
      originX: (minX + maxX!) / 2,
      originY: (minY! + maxY!) / 2,
    );
  }

  static const _metresPerDegreeLat = 110574.0;
  static const _metresPerDegreeLngAtEquator = 111320.0;

  List<double> toLngLat(double x, double y) {
    final lngScale =
        _metresPerDegreeLngAtEquator * math.cos(latitude * math.pi / 180);
    return [
      longitude + (x - originX) / lngScale,
      latitude + (y - originY) / _metresPerDegreeLat,
    ];
  }
}

const _wallTopM = 3.0;
const _slabM = 0.12;

/// Smallest gap between floors in the whole-building view, metres.
const defaultFloorPitchM = 4.0;

/// Gap between floors in the whole-building view: it grows with the plan so floors stay
/// apart under a tilted camera.
double floorPitch(List<MapFloor> floors) {
  var side = 0.0;
  for (final floor in floors) {
    final b = floor.frameBounds;
    if (b != null) side = math.max(side, math.max(b[2] - b[0], b[3] - b[1]));
  }
  return (side * 0.12).clamp(defaultFloorPitchM, 30.0);
}

List<double> floorBases(List<MapFloor> floors) {
  final pitch = floorPitch(floors);
  return [for (var i = 0; i < floors.length; i++) i * pitch];
}

/// Fill colour of a room by its category (the web editor's light palette).
String roomColor(MapSpace space, {Map<String, String> poiColors = const {}}) {
  if (space.poiId != null && poiColors[space.poiId] != null) {
    return poiColors[space.poiId]!;
  }
  if (space.hasKiosk) return '#7dd3fc';
  switch (space.category ?? space.spaceType) {
    case 'corridor':
    case 'lobby':
      return '#f6f2e9';
    case 'restroom':
      return '#c4b5fd';
    case 'elevator':
    case 'lift_shaft':
    case 'stair':
    case 'escalator':
      return '#f7cdd6';
    case 'room':
    case 'shop':
    case 'storage':
    case 'office':
    case 'kitchen':
      return space.poiId == null ? '#dbe1ea' : '#93b8f8';
    default:
      return '#c4cbd6';
  }
}

const selectedColor = '#1f5fd0';
const wallColor = '#f1f4f8';
const columnColor = '#aab3c2';

/// Layers of the feature collection, by `properties.kind`.
abstract final class IndoorKind {
  static const room = 'room';
  static const wall = 'wall';
  static const column = 'column';
}

/// The floors as one GeoJSON collection for fill-extrusion; each feature carries kind, base, height and color.
Map<String, dynamic> buildIndoorGeoJson({
  required List<FloorLayer> layers,
  required GeoAnchor anchor,
  String? selectedSpaceId,
  Map<String, String> poiColors = const {},
}) {
  final features = <Map<String, dynamic>>[];
  for (final layer in layers) {
    final floor = layer.floor;
    List<List<List<List<double>>>> project(Object? geometry) =>
        _polygons(geometry, anchor, floor.offsetX, floor.offsetY);

    for (final space in layer.spaces) {
      final selected = space.spaceId == selectedSpaceId;
      for (final polygon in project(space.geometry)) {
        features.add(
          _feature(
            polygon,
            kind: IndoorKind.room,
            base: layer.baseM,
            height: layer.baseM + (selected ? _slabM * 5 : _slabM),
            color: selected
                ? selectedColor
                : roomColor(space, poiColors: poiColors),
            properties: {
              'spaceId': space.spaceId,
              'floorId': floor.floorId,
              'selected': selected,
            },
          ),
        );
      }
    }
    for (final solid in layer.structure.solids) {
      final props = _properties(solid);
      final z0 = (props['z0M'] as num?)?.toDouble() ?? 0;
      final z1 = (props['z1M'] as num?)?.toDouble() ?? _wallTopM;
      for (final polygon in project(solid['geometry'])) {
        features.add(
          _feature(
            polygon,
            kind: IndoorKind.wall,
            base: layer.baseM + z0,
            height: layer.baseM + math.max(z1, z0 + 0.05),
            color: wallColor,
            properties: {'floorId': floor.floorId},
          ),
        );
      }
    }
    for (final column in layer.structure.columns) {
      final props = _properties(column);
      final z0 = (props['z0M'] as num?)?.toDouble() ?? 0;
      final z1 = (props['z1M'] as num?)?.toDouble() ?? _wallTopM;
      for (final polygon in project(column['geometry'])) {
        features.add(
          _feature(
            polygon,
            kind: IndoorKind.column,
            base: layer.baseM + z0,
            height: layer.baseM + math.max(z1, z0 + 0.05),
            color: columnColor,
            properties: {'floorId': floor.floorId},
          ),
        );
      }
    }
  }
  return {'type': 'FeatureCollection', 'features': features};
}

Map<String, dynamic> _feature(
  List<List<List<double>>> rings, {
  required String kind,
  required double base,
  required double height,
  required String color,
  required Map<String, Object?> properties,
}) {
  return {
    'type': 'Feature',
    'geometry': {'type': 'Polygon', 'coordinates': rings},
    'properties': {
      ...properties,
      'kind': kind,
      'base': base,
      'height': height,
      'color': color,
    },
  };
}

Map<String, dynamic> _properties(Map<String, dynamic> feature) =>
    feature['properties'] is Map
    ? Map<String, dynamic>.from(feature['properties'] as Map)
    : const {};

/// Polygons (rings of lng/lat) of a Polygon or MultiPolygon, moved by the floor offset; other geometry is left out.
List<List<List<List<double>>>> _polygons(
  Object? geometry,
  GeoAnchor anchor,
  double dx,
  double dy,
) {
  if (geometry is! Map) return const [];
  final coordinates = geometry['coordinates'];
  if (coordinates is! List) return const [];
  final List<Object?> polygons;
  switch (geometry['type']) {
    case 'Polygon':
      polygons = [coordinates];
    case 'MultiPolygon':
      polygons = coordinates;
    default:
      return const [];
  }
  final result = <List<List<List<double>>>>[];
  for (final polygon in polygons) {
    if (polygon is! List) continue;
    final rings = <List<List<double>>>[];
    for (final ring in polygon) {
      if (ring is! List || ring.length < 3) continue;
      final points = <List<double>>[];
      for (final point in ring) {
        if (point is! List || point.length < 2) continue;
        points.add(
          anchor.toLngLat(
            (point[0] as num).toDouble() + dx,
            (point[1] as num).toDouble() + dy,
          ),
        );
      }
      if (points.length >= 3) rings.add(points);
    }
    if (rings.isNotEmpty) result.add(rings);
  }
  return result;
}

/// Where a room's POI sits, as longitude/latitude, for the camera to fly to.
List<double> spaceLngLat(MapSpace space, MapFloor floor, GeoAnchor anchor) {
  return anchor.toLngLat(
    space.anchorX + floor.offsetX,
    space.anchorY + floor.offsetY,
  );
}

/// Features of the route layer, by `properties.kind`.
abstract final class RouteKind {
  static const line = 'line';
  static const start = 'start';
  static const end = 'end';
  static const ride = 'ride';

  static const step = 'step';

  /// An area closed for now (a zone block): a polygon under the route.
  static const blocked = 'blocked';
}

List<double> _planLngLat(
  List<double> point,
  MapFloor floor,
  GeoAnchor anchor,
) => anchor.toLngLat(point[0] + floor.offsetX, point[1] + floor.offsetY);

Map<String, dynamic> _routeFeature(
  String kind,
  String type,
  Object coordinates,
) => {
  'type': 'Feature',
  'properties': {'kind': kind},
  'geometry': {'type': type, 'coordinates': coordinates},
};

Map<String, dynamic> buildRouteGeoJson({
  required RouteResult route,
  required MapFloor floor,
  required GeoAnchor anchor,
  int? stepIndex,
}) {
  final features = <Map<String, dynamic>>[];
  for (final area in route.blockedAreas) {
    if (area.floorId != floor.floorId || area.rings.isEmpty) continue;
    features.add(
      _routeFeature(RouteKind.blocked, 'Polygon', [
        for (final ring in area.rings)
          [
            for (final p in ring) _planLngLat(p, floor, anchor),
            // GeoJSON rings end where they start
            if (ring.first[0] != ring.last[0] || ring.first[1] != ring.last[1])
              _planLngLat(ring.first, floor, anchor),
          ],
      ]),
    );
  }
  final legs = route.legs;
  for (var i = 0; i < legs.length; i++) {
    final leg = legs[i];
    if (leg.floorId != floor.floorId || leg.coordinates.length < 2) continue;
    features.add(
      _routeFeature(RouteKind.line, 'LineString', [
        for (final p in leg.coordinates) _planLngLat(p, floor, anchor),
      ]),
    );
  }
  final stepLeg = stepIndex == null ? null : route.legIndexOfStep(stepIndex);
  final stepLine = stepIndex == null ? null : route.stepLine(stepIndex);
  if (stepLeg != null &&
      legs[stepLeg].floorId == floor.floorId &&
      stepLine != null &&
      stepLine.length >= 2) {
    features.add(
      _routeFeature(RouteKind.step, 'LineString', [
        for (final p in stepLine) _planLngLat(p, floor, anchor),
      ]),
    );
  }
  bool onFloor(int i) =>
      i >= 0 &&
      i < legs.length &&
      legs[i].floorId == floor.floorId &&
      legs[i].coordinates.isNotEmpty;
  if (onFloor(0) && !route.transitions.any((t) => t.afterLeg == -1)) {
    features.add(
      _routeFeature(
        RouteKind.start,
        'Point',
        _planLngLat(legs.first.coordinates.first, floor, anchor),
      ),
    );
  }
  if (onFloor(legs.length - 1)) {
    features.add(
      _routeFeature(
        RouteKind.end,
        'Point',
        _planLngLat(legs.last.coordinates.last, floor, anchor),
      ),
    );
  }
  for (final t in route.transitions) {
    if (onFloor(t.afterLeg)) {
      features.add(
        _routeFeature(
          RouteKind.ride,
          'Point',
          _planLngLat(legs[t.afterLeg].coordinates.last, floor, anchor),
        ),
      );
    }
    if (onFloor(t.afterLeg + 1)) {
      features.add(
        _routeFeature(
          RouteKind.ride,
          'Point',
          _planLngLat(legs[t.afterLeg + 1].coordinates.first, floor, anchor),
        ),
      );
    }
  }
  return {'type': 'FeatureCollection', 'features': features};
}

/// Where the camera stands and which way it faces to follow a leg.
class LegView {
  const LegView({required this.target, required this.bearing});

  final List<double> target;

  final double bearing;
}

/// The view that follows [leg]: [lookAheadM] metres along it, facing the way it goes.
LegView? legView(
  RouteLeg leg,
  MapFloor floor,
  GeoAnchor anchor, {
  double lookAheadM = 12,
}) {
  final points = leg.coordinates;
  if (points.length < 2) return null;
  final total = [
    for (var i = 0; i + 1 < points.length; i++)
      _dist(points[i + 1][0] - points[i][0], points[i + 1][1] - points[i][1]),
  ].fold<double>(0, (a, b) => a + b);
  if (total <= 0) return null;
  final ahead = math.min(lookAheadM, total / 2);
  var left = ahead;
  var point = points.first;
  for (var i = 0; i + 1 < points.length; i++) {
    final dx = points[i + 1][0] - points[i][0];
    final dy = points[i + 1][1] - points[i][1];
    final length = _dist(dx, dy);
    if (length >= left) {
      final t = length == 0 ? 0.0 : left / length;
      point = [points[i][0] + dx * t, points[i][1] + dy * t];
      left = 0;
      break;
    }
    left -= length;
    point = points[i + 1];
  }
  // Face towards a point further on, so a bend near the start does not turn the view.
  final facing = _pointAlong(points, math.min(lookAheadM * 2, total));
  final bearing = _bearingDegrees(points.first, facing);
  return LegView(target: _planLngLat(point, floor, anchor), bearing: bearing);
}

List<double> _pointAlong(List<List<double>> points, double distance) {
  var left = distance;
  for (var i = 0; i + 1 < points.length; i++) {
    final dx = points[i + 1][0] - points[i][0];
    final dy = points[i + 1][1] - points[i][1];
    final length = _dist(dx, dy);
    if (length >= left && length > 0) {
      final t = left / length;
      return [points[i][0] + dx * t, points[i][1] + dy * t];
    }
    left -= length;
  }
  return points.last;
}

double _dist(double dx, double dy) => math.sqrt(dx * dx + dy * dy);

/// Degrees clockwise from north (the plan's +y) of the way from [a] to [b].
double _bearingDegrees(List<double> a, List<double> b) {
  final degrees = math.atan2(b[0] - a[0], b[1] - a[1]) * 180 / math.pi;
  return (degrees + 360) % 360;
}

/// Convert route features to local metres without treating polygon rings as points.
List<Map<String, dynamic>> ownerRouteFeatures(
  Map<String, dynamic>? geoJson,
  List<double> Function(List<double>) toLocal,
) {
  List<double> point(Object? value) =>
      toLocal((value as List).cast<num>().map((n) => n.toDouble()).toList());
  return [
    for (final feature in geoJson?['features'] as List? ?? const [])
      if (feature['geometry'] case final Map geometry)
        {
          'kind': feature['properties']['kind'],
          'type': geometry['type'],
          'points': switch (geometry['type']) {
            'Point' => [point(geometry['coordinates'])],
            'LineString' => [
              for (final p in geometry['coordinates'] as List) point(p),
            ],
            _ => <List<double>>[],
          },
          if (geometry['type'] == 'Polygon')
            'rings': [
              for (final ring in geometry['coordinates'] as List)
                [for (final p in ring as List) point(p)],
            ],
        },
  ];
}

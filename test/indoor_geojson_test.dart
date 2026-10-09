import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';

const _floor = MapFloor(
  floorId: 'f1',
  floorVersionId: 'v1',
  name: 'Tầng 1',
  number: '1',
  displayOrder: 1,
  offsetX: 10,
  offsetY: 0,
);

MapSpace _space(String id, {String? poi}) => MapSpace(
  spaceId: id,
  engineKey: 'space:$id',
  floorId: 'f1',
  category: 'shop',
  geometry: const {
    'type': 'Polygon',
    'coordinates': [
      [
        [0.0, 0.0],
        [4.0, 0.0],
        [4.0, 3.0],
        [0.0, 3.0],
        [0.0, 0.0],
      ],
    ],
  },
  anchorX: 2,
  anchorY: 1.5,
  poiId: poi,
  poiName: poi,
);

FloorStructure _structure() => const FloorStructure(
  floorVersionId: 'v1',
  solids: [
    {
      'type': 'Feature',
      'properties': {'z0M': 0.0, 'z1M': 3.0},
      'geometry': {
        'type': 'MultiPolygon',
        'coordinates': [
          [
            [
              [0.0, 0.0],
              [1.0, 0.0],
              [1.0, 1.0],
              [0.0, 0.0],
            ],
          ],
        ],
      },
    },
    {
      'type': 'Feature',
      'properties': <String, dynamic>{},
      'geometry': {
        'type': 'LineString',
        'coordinates': [
          [0.0, 0.0],
          [1.0, 1.0],
        ],
      },
    },
  ],
  columns: [],
);

void main() {
  const anchor = GeoAnchor(10.8, 106.7);

  test('projects metres to longitude and latitude around the anchor', () {
    final point = anchor.toLngLat(0, 0);
    expect(point, [106.7, 10.8]);
    final north = anchor.toLngLat(0, 110.574);
    expect(north[1], closeTo(10.801, 1e-9));
    final east = anchor.toLngLat(111.32 * 0.9822, 0);
    expect(east[0], greaterThan(106.7));
  });

  test('floorBases explodes the floors by a gap that grows with the plan', () {
    MapFloor floor(int order, {double? elevation, List<double>? bounds}) =>
        MapFloor(
          floorId: 'f$order',
          floorVersionId: 'v$order',
          name: '',
          number: '$order',
          displayOrder: order,
          elevation: elevation,
          frameBounds: bounds,
        );
    // No frame: the minimum gap.
    expect(floorBases([floor(1), floor(2)]), [0, defaultFloorPitchM]);
    expect(floorBases(const []), isEmpty);
    // A 140 m plan: 12% of the long side, whatever the elevations say. Real
    // data had 11.5, 7 and 11.5, which are not even in floor order.
    const bounds = [0.0, 0.0, 140.0, 110.0];
    final bases = floorBases([
      floor(1, elevation: 11.5, bounds: bounds),
      floor(2, elevation: 7, bounds: bounds),
      floor(3, elevation: 11.5, bounds: bounds),
    ]);
    expect(bases[0], 0);
    expect(bases[1], closeTo(16.8, 1e-9));
    expect(bases[2], closeTo(33.6, 1e-9));
    // A huge plan is capped.
    expect(
      floorPitch([
        floor(1, bounds: const [0, 0, 1000, 10]),
      ]),
      30,
    );
  });

  test('centredOn puts the middle of a far-away CAD plan on the anchor', () {
    const floor = MapFloor(
      floorId: 'f',
      floorVersionId: 'v',
      name: '',
      number: '1',
      displayOrder: 1,
      frameBounds: [184000, 55500, 184100, 55600],
    );
    final centred = anchor.centredOn([floor]);
    expect(centred.originX, 184050);
    expect(centred.originY, 55550);
    expect(centred.toLngLat(184050, 55550), [106.7, 10.8]);
  });

  test('rooms, walls and floors become extrusions with base and height', () {
    final data = buildIndoorGeoJson(
      layers: [
        FloorLayer(
          floor: _floor,
          structure: _structure(),
          spaces: [_space('a', poi: 'Cafe')],
          baseM: 4,
        ),
      ],
      anchor: anchor,
      selectedSpaceId: 'a',
    );
    final features = (data['features'] as List).cast<Map<String, dynamic>>();
    final room = features.firstWhere((f) => f['properties']['kind'] == 'room');
    final wall = features.firstWhere((f) => f['properties']['kind'] == 'wall');

    expect(features, hasLength(2), reason: 'the line wall is not drawn');
    expect(room['properties']['spaceId'], 'a');
    expect(room['properties']['color'], selectedColor);
    expect(room['properties']['base'], 4);
    expect(room['properties']['height'], greaterThan(4.12));
    expect(wall['properties']['base'], 4);
    expect(wall['properties']['height'], 7);
  });

  test('the floor offset moves the plan east of the anchor', () {
    final data = buildIndoorGeoJson(
      layers: [
        FloorLayer(
          floor: _floor,
          structure: const FloorStructure(
            floorVersionId: 'v1',
            solids: [],
            columns: [],
          ),
          spaces: [_space('a')],
          baseM: 0,
        ),
      ],
      anchor: anchor,
    );
    final ring =
        ((data['features'] as List).first['geometry']['coordinates'] as List)
                .first
            as List;
    final firstLng = (ring.first as List)[0] as double;
    expect(firstLng, closeTo(anchor.toLngLat(10, 0)[0], 1e-12));
  });

  test('spaceLngLat follows the same offset', () {
    final target = spaceLngLat(_space('a'), _floor, anchor);
    expect(target, anchor.toLngLat(12, 1.5));
  });
}

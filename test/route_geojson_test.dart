import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';

import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'support/fake_route_source.dart';

const _f1 = MapFloor(
  floorId: 'f1',
  floorVersionId: 'v1',
  name: 'Tầng 1',
  number: '1',
  displayOrder: 1,
  offsetX: 100,
  offsetY: 50,
);
const _f2 = MapFloor(
  floorId: 'f2',
  floorVersionId: 'v2',
  name: 'Tầng 2',
  number: '2',
  displayOrder: 2,
  offsetX: 100,
  offsetY: 50,
);

List<Map<String, dynamic>> _features(
  Map<String, dynamic> collection,
  String kind,
) => [
  for (final f in collection['features'] as List)
    if ((f as Map)['properties']['kind'] == kind) Map<String, dynamic>.from(f),
];

void main() {
  test(
    'Owner route serialization handles blocked polygon rings and route lines together',
    () {
      final converted = ownerRouteFeatures({
        'features': [
          {
            'properties': {'kind': 'blocked'},
            'geometry': {
              'type': 'Polygon',
              'coordinates': [
                [
                  [1, 2],
                  [3, 2],
                  [3, 4],
                  [1, 2],
                ],
              ],
            },
          },
          {
            'properties': {'kind': 'line'},
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [1, 2],
                [3, 4],
              ],
            },
          },
        ],
      }, (p) => [p[0] + 10, p[1] + 20]);
      expect(converted.first['points'], isEmpty);
      expect(converted.first['rings'], [
        [
          [11.0, 22.0],
          [13.0, 22.0],
          [13.0, 24.0],
          [11.0, 22.0],
        ],
      ]);
      expect(converted.last['points'], [
        [11.0, 22.0],
        [13.0, 24.0],
      ]);
      expect(() => jsonEncode(converted), returnsNormally);
    },
  );

  const anchor = GeoAnchor(10.8, 106.7, originX: 100, originY: 50);

  test('draws the line and the marks of the floor it is asked for', () {
    final geo = buildRouteGeoJson(
      route: twoFloorRoute(),
      floor: _f1,
      anchor: anchor,
    );

    final lines = _features(geo, RouteKind.line);
    expect(lines, hasLength(1));
    expect((lines.single['geometry']['coordinates'] as List), hasLength(3));
    // The plan point (0, 0) sits at floor offset (100, 50): the anchor's origin.
    final first =
        (lines.single['geometry']['coordinates'] as List).first as List;
    expect(first[0], closeTo(106.7, 1e-9));
    expect(first[1], closeTo(10.8, 1e-9));

    expect(_features(geo, RouteKind.start), hasLength(1));
    expect(
      _features(geo, RouteKind.end),
      isEmpty,
    ); // the end is on the other floor
    expect(
      _features(geo, RouteKind.ride),
      hasLength(1),
    ); // where the elevator is taken
  });

  test(
    'the other floor has its own line, the end and the elevator landing',
    () {
      final geo = buildRouteGeoJson(
        route: twoFloorRoute(),
        floor: _f2,
        anchor: anchor,
      );

      expect(_features(geo, RouteKind.line), hasLength(1));
      expect(_features(geo, RouteKind.start), isEmpty);
      expect(_features(geo, RouteKind.end), hasLength(1));
      expect(_features(geo, RouteKind.ride), hasLength(1));
    },
  );

  test('draws the stretch of the step followed, only on its floor', () {
    final route = twoFloorRoute();

    final onF1 = buildRouteGeoJson(
      route: route,
      floor: _f1,
      anchor: anchor,
      stepIndex: 0,
    );
    final onF2 = buildRouteGeoJson(
      route: route,
      floor: _f2,
      anchor: anchor,
      stepIndex: 0,
    );
    final ride = buildRouteGeoJson(
      route: route,
      floor: _f1,
      anchor: anchor,
      stepIndex: 1,
    );

    expect(_features(onF1, RouteKind.step), hasLength(1));
    expect(_features(onF2, RouteKind.step), isEmpty);
    expect(_features(ride, RouteKind.step), isEmpty);
  });

  test('a floor the route does not touch has nothing', () {
    const other = MapFloor(
      floorId: 'f9',
      floorVersionId: 'v9',
      name: 'Tầng 9',
      number: '9',
      displayOrder: 9,
    );

    final geo = buildRouteGeoJson(
      route: twoFloorRoute(),
      floor: other,
      anchor: anchor,
    );

    expect(geo['features'], isEmpty);
  });

  group('following a leg', () {
    RouteLeg leg(List<List<double>> points) =>
        RouteLeg(floorId: 'f1', distanceM: 0, coordinates: points);

    test('faces the way the leg goes, clockwise from north', () {
      expect(
        legView(
          leg([
            [0, 0],
            [0, 30],
          ]),
          _f1,
          anchor,
        )!.bearing,
        closeTo(0, 1e-6),
      );
      expect(
        legView(
          leg([
            [0, 0],
            [30, 0],
          ]),
          _f1,
          anchor,
        )!.bearing,
        closeTo(90, 1e-6),
      );
      expect(
        legView(
          leg([
            [0, 0],
            [0, -30],
          ]),
          _f1,
          anchor,
        )!.bearing,
        closeTo(180, 1e-6),
      );
      expect(
        legView(
          leg([
            [0, 0],
            [-30, 0],
          ]),
          _f1,
          anchor,
        )!.bearing,
        closeTo(270, 1e-6),
      );
    });

    test('stands a little way along the leg, not at its start', () {
      final view = legView(
        leg([
          [0, 0],
          [40, 0],
        ]),
        _f1,
        anchor,
      )!;
      final start = anchor.toLngLat(100, 50);

      expect(view.target[0], greaterThan(start[0]));
      expect(view.target[1], closeTo(start[1], 1e-9));
    });

    test('a short leg is centred on its middle', () {
      final view = legView(
        leg([
          [0, 0],
          [10, 0],
        ]),
        _f1,
        anchor,
      )!;
      final middle = anchor.toLngLat(105, 50);

      expect(view.target[0], closeTo(middle[0], 1e-9));
    });

    test('a leg without a length has no view', () {
      expect(
        legView(
          leg([
            [1, 1],
          ]),
          _f1,
          anchor,
        ),
        isNull,
      );
      expect(
        legView(
          leg([
            [1, 1],
            [1, 1],
          ]),
          _f1,
          anchor,
        ),
        isNull,
      );
    });
  });

  test('draws the areas closed for now on their floor, as closed polygons', () {
    final route = RouteResult.fromJson({
      'from': 'A',
      'to': 'B',
      'legs': [
        {
          'floorId': 'f1',
          'distanceM': 10,
          'coordinates': [
            [0, 0],
            [10, 0],
          ],
        },
      ],
      'blockedAreas': [
        {
          'blockId': 'b1',
          'floorId': 'f1',
          'label': 'Sàn ướt',
          'rings': [
            [
              [4, -1],
              [6, -1],
              [6, 1],
              [4, 1],
            ],
          ],
        },
        {
          'blockId': 'b2',
          'floorId': 'f2',
          'rings': [
            [
              [0, 0],
              [1, 0],
              [1, 1],
              [0, 0],
            ],
          ],
        },
      ],
    });

    expect(route.blockedAreas, hasLength(2));
    expect(route.blockedAreas.first.label, 'Sàn ướt');

    final onF1 = _features(
      buildRouteGeoJson(route: route, floor: _f1, anchor: anchor),
      RouteKind.blocked,
    );
    expect(onF1, hasLength(1));
    final ring =
        (onF1.single['geometry']['coordinates'] as List).single as List;
    expect(ring, hasLength(5));
    expect(ring.first, ring.last);
    // drawn under the route, which is still there
    expect(
      _features(
        buildRouteGeoJson(route: route, floor: _f1, anchor: anchor),
        RouteKind.line,
      ),
      hasLength(1),
    );
  });

  test('a route with no blocked areas parses to none', () {
    expect(RouteResult.fromJson({'legs': []}).blockedAreas, isEmpty);
  });
}

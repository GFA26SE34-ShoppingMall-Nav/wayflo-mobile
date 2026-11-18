import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';

void main() {
  test(
    'canvas conversion round-trips original drawing coordinates and flips Y exactly once',
    () {
      final projection = IncidentPlanProjection(
        const Rect.fromLTRB(100, -200, 300, -100),
        const Size(360, 600),
      );
      for (final point in [
        const Offset(100, -200),
        const Offset(300, -100),
        const Offset(123.25, -140.5),
      ]) {
        final roundTrip = projection.toPlan(projection.toCanvas(point))!;
        expect(roundTrip.dx, closeTo(point.dx, .000001));
        expect(roundTrip.dy, closeTo(point.dy, .000001));
      }
      expect(
        projection.toCanvas(const Offset(100, -100)).dy,
        lessThan(projection.toCanvas(const Offset(100, -200)).dy),
      );
      expect(
        projection.toPlan(Offset.zero),
        isNull,
        reason: 'Canvas margins are not drawing points',
      );
    },
  );

  test(
    'plan bounds use drawing geometry, not CAD offsets, anchors or fabricated defaults',
    () {
      final plan = IncidentFloorPlan(
        spaces: const [
          MapSpace(
            spaceId: 's',
            engineKey: 's',
            floorId: 'f',
            anchorX: 9999,
            anchorY: 9999,
            geometry: {
              'type': 'Polygon',
              'coordinates': [
                [
                  [100, -200],
                  [300, -200],
                  [300, -100],
                  [100, -100],
                  [100, -200],
                ],
              ],
            },
          ),
        ],
        structure: const FloorStructure(
          floorVersionId: 'v',
          solids: [],
          columns: [],
        ),
      );
      expect(plan.bounds, const Rect.fromLTRB(100, -200, 300, -100));
      expect(
        IncidentFloorPlan(spaces: [], structure: plan.structure).bounds,
        isNull,
      );
    },
  );

  test(
    'geometry supports multipolygons and holes and skips malformed coordinates',
    () {
      final rings = incidentGeometryRings({
        'type': 'MultiPolygon',
        'coordinates': [
          [
            [
              [0, 0],
              [10, 0],
              [10, 10],
            ],
            [
              [2, 2],
              [3, 2],
              [3, 3],
            ],
          ],
          [
            [
              [20, 20],
              [30, 20],
              [30, 30],
              ['bad', null],
              [double.nan, 4],
            ],
          ],
        ],
      });
      expect(rings.length, 3);
      expect(rings.last, const [
        Offset(20, 20),
        Offset(30, 20),
        Offset(30, 30),
      ]);
      expect(
        incidentGeometryRings({
          'type': 'LineString',
          'coordinates': [
            [0, 0],
            [1, 1],
          ],
        }),
        isEmpty,
      );
    },
  );

  test(
    'zero is a real coordinate; missing floor and non-finite points are invalid',
    () {
      expect(
        const IncidentLocation(
          buildingId: 'b',
          floorId: 'f',
          floorName: 'G',
          x: 0,
          y: 0,
        ).isValid,
        isTrue,
      );
      expect(
        const IncidentLocation(
          buildingId: 'b',
          floorId: '',
          floorName: '',
          x: 1,
          y: 2,
        ).isValid,
        isFalse,
      );
      expect(
        const IncidentLocation(
          buildingId: 'b',
          floorId: 'f',
          floorName: '',
          x: double.infinity,
          y: 2,
        ).isValid,
        isFalse,
      );
    },
  );
}

import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

class _PendingMetadataSource extends FakeMapSource {
  final paint =
      Completer<
        ({
          Map<String, String> colors,
          Map<String, String> logos,
          Map<String, String> brands,
          Map<String, String> photos,
        })
      >();
  final kioskNotes = Completer<Map<String, MapKiosk>>();

  @override
  Future<
    ({
      Map<String, String> colors,
      Map<String, String> logos,
      Map<String, String> brands,
      Map<String, String> photos,
    })
  >
  getPoiPaint(String buildingId) => paint.future;

  @override
  Future<Map<String, MapKiosk>> getKiosks(String buildingId) =>
      kioskNotes.future;
}

class _AtmMapSource extends FakeMapSource {
  @override
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async => [
    MapSpace(
      spaceId: 'atm-${floor.floorId}',
      engineKey: 'atm',
      floorId: floor.floorId,
      geometry: const {
        'type': 'Polygon',
        'coordinates': [
          [
            [0, 0],
            [4, 0],
            [4, 4],
            [0, 4],
            [0, 0],
          ],
        ],
      },
      anchorX: 2,
      anchorY: 2,
      spaceType: 'room',
      amenityKind: 'ATM',
      amenityName: 'ATM khu B',
      amenityNote: 'Cạnh cửa vào',
      routable: false,
    ),
  ];
}

void main() {
  test(
    'ATM classification and anchors reach the bundled 3D renderer',
    () async {
      final controller = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(10, 106),
        dataSource: _AtmMapSource(),
      );
      addTearDown(controller.dispose);
      await controller.load();
      final space = (controller.ownerFloorModels.first['spaces'] as List).first;
      expect(space['amenityKind'], 'ATM');
      expect(space['amenityName'], 'ATM khu B');
      expect(space['amenityNote'], 'Cạnh cửa vào');
      expect(space['routable'], false);
      expect(space['anchorX'], 2);
      expect(space['anchorY'], 2);
      expect(space['spaceType'], 'room');
    },
  );

  test(
    'map is ready before optional data and applies logos after a floor switch',
    () async {
      final source = _PendingMetadataSource();
      final controller = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(10, 106),
        dataSource: source,
      );
      addTearDown(controller.dispose);
      await controller.load().timeout(const Duration(seconds: 1));
      expect(controller.status, Building3DStatus.ready);
      expect(controller.ownerFloorModels, hasLength(2));
      await controller.selectFloor('f2');

      final updated = Completer<void>();
      controller.addListener(() {
        if (controller.visiblePoiLogos.isNotEmpty && !updated.isCompleted) {
          updated.complete();
        }
      });
      source.paint.complete((
        colors: <String, String>{},
        logos: <String, String>{},
        brands: {'Haidilao': 'brand'},
        photos: {'Haidilao': 'https://example.com/store.jpg'},
      ));
      source.kioskNotes.complete({});
      await updated.future.timeout(const Duration(seconds: 1));
      expect(controller.visiblePoiLogos['Haidilao']?.brandId, 'brand');
      expect(
        controller.visiblePoiLogos['Haidilao']?.photo,
        'https://example.com/store.jpg',
      );
    },
  );

  test(
    'milestones focus the elevator departure and arrival on their floors',
    () async {
      final controller = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(10, 106),
        dataSource: FakeMapSource(),
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.showRoute(twoFloorRoute());

      await controller.focusStep(1);
      expect(controller.selectedFloorId, 'f1');
      expect(controller.routeMilestone, [10.0, 5.0]);
      await controller.focusStep(3);
      expect(controller.selectedFloorId, 'f2');
      expect(controller.routeMilestone, [20.0, 5.0]);
      await controller.focusStep(0);
      expect(controller.selectedFloorId, 'f1');
      expect(controller.routeMilestone, [0.0, 0.0]);
      await controller.showRoute(twoFloorRoute(), wholeBuilding: true);
      expect(controller.selectedFloorId, isNull);
      expect(controller.focusedStep, isNull);
      expect(controller.focusTarget, isNull);
      expect(controller.focusBearing, isNull);
      expect(controller.routeMilestone, isNull);
      await controller.focusStep(3);
      await controller.showRouteFloor('f1');
      expect(controller.focusTarget, isNull);
      expect(controller.routeMilestone, isNull);
    },
  );

  test(
    'Owner canvas receives serializable geometry without credentials',
    () async {
      final c = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(10, 106),
        dataSource: FakeMapSource(),
      );
      addTearDown(c.dispose);
      await c.load();
      final models = c.ownerFloorModels;
      expect(models.length, 2);
      expect(models.map((m) => m['elevation']), [0.0, 4.0]);
      expect(models.first['spaces'], isNotEmpty);
      expect(models.first['structure']['solids']['type'], 'FeatureCollection');
      final encoded = jsonEncode(models);
      expect(encoded, isNot(contains('accessToken')));
      expect(encoded, isNot(contains('refreshToken')));
      await c.selectFloor('f2');
      expect(c.ownerFloorModels.length, 2);
    },
  );

  for (final ride in ['elevator', 'escalator']) {
    for (final (departure, arrival) in [('f1', 'f2'), ('f2', 'f1')]) {
      test(
        '$ride sends the next milestone and walking line to $arrival',
        () async {
          const anchor = GeoAnchor(10, 106);
          final controller = Building3DController(
            buildingId: 'b',
            anchor: anchor,
            dataSource: FakeMapSource(),
          );
          addTearDown(controller.dispose);
          await controller.load();
          await controller.showRoute(
            RouteResult(
              from: 'Start',
              to: 'End',
              arrival: 'inside',
              distanceM: 16,
              durationS: 30,
              legs: [
                RouteLeg(
                  floorId: departure,
                  distanceM: 8,
                  coordinates: const [
                    [0, 5],
                    [8, 5],
                  ],
                ),
                RouteLeg(
                  floorId: arrival,
                  distanceM: 8,
                  coordinates: const [
                    [11, 7],
                    [19, 7],
                  ],
                ),
              ],
              transitions: [
                RouteTransition(
                  type: ride,
                  fromFloorId: departure,
                  toFloorId: arrival,
                  afterLeg: 0,
                ),
              ],
              steps: [
                RouteStep(
                  kind: RouteStepKind.vertical,
                  text: 'Đổi tầng',
                  floorId: departure,
                  rideType: ride,
                  point: const [8, 5],
                ),
                RouteStep(
                  kind: RouteStepKind.walk,
                  text: 'Ra khỏi thang',
                  floorId: arrival,
                  legIndex: 1,
                  fromIndex: 0,
                  toIndex: 1,
                ),
                RouteStep(
                  kind: RouteStepKind.arrive,
                  text: 'Đã đến nơi',
                  floorId: arrival,
                ),
              ],
            ),
          );

          await controller.focusStep(0);
          expect(controller.selectedFloorId, departure);
          expect(controller.routeMilestone, [8, 5]);
          await controller.focusStep(1);
          expect(controller.selectedFloorId, arrival);
          expect(controller.routeMilestone, [11, 7]);
          final features = ownerRouteFeatures(
            controller.routeGeoJson,
            (point) => point,
          );
          final step = features.singleWhere(
            (feature) => feature['kind'] == RouteKind.step,
          );
          expect(step['points'], [
            anchor.toLngLat(11, 7),
            anchor.toLngLat(19, 7),
          ]);

          await controller.focusStep(0);
          expect(controller.selectedFloorId, departure);
          expect(controller.routeMilestone, [8, 5]);
        },
      );
    }
  }
}

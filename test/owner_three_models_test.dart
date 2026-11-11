import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

class _PendingMetadataSource extends FakeMapSource {
  final paint =
      Completer<
        ({
          Map<String, String> colors,
          Map<String, String> logos,
          Map<String, String> brands,
        })
      >();
  final kioskNotes = Completer<Map<String, MapKiosk>>();

  @override
  Future<
    ({
      Map<String, String> colors,
      Map<String, String> logos,
      Map<String, String> brands,
    })
  >
  getPoiPaint(String buildingId) => paint.future;

  @override
  Future<Map<String, MapKiosk>> getKiosks(String buildingId) =>
      kioskNotes.future;
}

void main() {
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
      ));
      source.kioskNotes.complete({});
      await updated.future.timeout(const Duration(seconds: 1));
      expect(controller.visiblePoiLogos['Haidilao']?.brandId, 'brand');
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
  test('invalid elevations use the same 4 metre order as the web', () async {
    const floors = [
      MapFloor(
        floorId: 'f1',
        floorVersionId: 'v1',
        name: 'L1',
        number: '1',
        displayOrder: 1,
        elevation: 12,
      ),
      MapFloor(
        floorId: 'f2',
        floorVersionId: 'v2',
        name: 'L2',
        number: '2',
        displayOrder: 2,
        elevation: 12,
      ),
    ];
    final c = Building3DController(
      buildingId: 'b',
      anchor: const GeoAnchor(10, 106),
      dataSource: FakeMapSource(floors: floors),
    );
    addTearDown(c.dispose);
    await c.load();
    expect(c.ownerFloorModels.map((m) => m['elevation']), [0.0, 4.0]);
  });
}

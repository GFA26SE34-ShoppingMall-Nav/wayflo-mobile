import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'support/fake_map_source.dart';

void main() {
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

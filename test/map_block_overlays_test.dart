import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'support/fake_map_source.dart';

void main() {
  test(
    'map refresh passes active closure geometry and lift stops to the scene',
    () async {
      late MapBlocks current;
      final c = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(10, 106),
        dataSource: FakeMapSource(),
        loadMapBlocks: (_) async => current,
      );
      addTearDown(c.dispose);
      current = MapBlocks.fromJson({
        'version': 'v',
        'blocks': [
          {
            'blockId': 'z',
            'targetType': 'ZONE',
            'floorId': 'f1',
            'phase': 'IN_FORCE',
            'zone': {
              'type': 'Polygon',
              'coordinates': [
                [
                  [0, 0],
                  [5, 0],
                  [5, 5],
                  [0, 0],
                ],
              ],
            },
          },
          {
            'blockId': 'e',
            'targetType': 'EDGE',
            'floorId': 'f2',
            'phase': 'IN_FORCE',
            'line': [
              [1, 2],
              [3, 4],
            ],
          },
          {
            'blockId': 'lift',
            'targetType': 'CONNECTOR',
            'phase': 'IN_FORCE',
            'reasonCode': 'MAINTENANCE',
            'stops': [
              {'floorId': 'f2', 'x': 0, 'y': 12},
              {'floorId': 'f1', 'x': 0, 'y': null},
            ],
          },
          {
            'blockId': 's',
            'targetType': 'NODE',
            'floorId': 'f1',
            'floorVersionId': 'old',
            'x': 1,
            'y': 2,
            'phase': 'IN_FORCE',
          },
          {
            'blockId': 'end',
            'targetType': 'NODE',
            'floorId': 'f1',
            'x': 1,
            'y': 2,
            'phase': 'ENDED',
          },
          {
            'blockId': 'unknown',
            'targetType': 'NODE',
            'floorId': 'unknown',
            'x': 1,
            'y': 2,
            'phase': 'IN_FORCE',
          },
        ],
      });
      await c.load();
      expect(await c.refreshMapBlocks(), 'v');
      expect(c.mapBlocks!.blocks.first.zone, isNotNull);
      expect(c.mapBlocks!.blocks[1].line, [
        [1.0, 2.0],
        [3.0, 4.0],
      ]);
      expect(c.ownerBlocks.map((b) => b['blockId']), ['z', 'e', 'lift']);
      expect(c.ownerBlocks[1]['line'], [
        [1.0, 2.0],
        [3.0, 4.0],
      ]);
      expect(c.ownerBlocks.last['stops'], [
        {'floorId': 'f2', 'x': 0.0, 'y': 12.0},
      ]);
      current = const MapBlocks(version: 'v2', blocks: []);
      expect(await c.refreshMapBlocks(), 'v2');
      expect(c.ownerBlocks, isEmpty);
    },
  );
}

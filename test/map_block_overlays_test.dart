import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'support/fake_map_source.dart';

void main() {
  test(
    'block parser preserves precise backend geometry and overlays ignore stale floors',
    () async {
      final c = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(10, 106),
        dataSource: FakeMapSource(),
      );
      addTearDown(c.dispose);
      await c.load();
      c.mapBlocks = MapBlocks.fromJson({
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
      expect(c.mapBlocks!.blocks.first.zone, isNotNull);
      expect(c.mapBlocks!.blocks[1].line, [
        [1.0, 2.0],
        [3.0, 4.0],
      ]);
      expect(c.ownerBlocks.map((b) => b['id']), ['z', 'e']);
      expect(c.ownerBlocks[1]['geometry']['coordinates'], [
        [1.0, 2.0],
        [3.0, 4.0],
      ]);
    },
  );
}

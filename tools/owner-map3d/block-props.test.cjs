const assert = require('node:assert/strict');
const { resolve } = require('node:path');
const { test } = require('node:test');
const { buildSync } = require('esbuild');

const bundle = buildSync({entryPoints: [resolve(__dirname, 'block-props.ts')],
  bundle: true, write: false, platform: 'node', format: 'cjs'}).outputFiles[0].text;
const mod = {exports: {}};
new Function('module', 'exports', bundle)(mod, mod.exports);
const { blockProps, floorBlocks, routeOnlyZones } = mod.exports;

test('draws only this floor’s lift stops and shifts each closure once', () => {
  const block = { blockId: 'lift', targetType: 'CONNECTOR', floorId: null,
    reasonCode: 'MAINTENANCE', x: null, y: null, stops: [
      { floorId: 'f1', x: 0, y: 1 }, { floorId: 'f2', x: 2, y: 3 },
    ] };
  const props = blockProps(floorBlocks([block], 'f2', [10, -5]), 'f2', [], []);
  assert.equal(props.length, 1);
  assert.equal(props[0].kind, 'barrier');
  assert.deepEqual(props[0].barriers, [{ x: 12, y: -2, angle: 0, length: 2.9 }]);
  assert.deepEqual(floorBlocks([block], 'f3', [10, -5]), []);
});

test('a rendered fence suppresses its duplicate route overlay on the same floor', () => {
  const rings = [[[1, 0], [3, 0], [3, 2], [1, 0]]];
  const zone = { blockId: 'fence', targetType: 'ZONE', floorId: 'f1',
    reasonCode: 'CONSTRUCTION', x: null, y: null, stops: [],
    zone: { type: 'Polygon', coordinates: rings } };
  const props = blockProps(floorBlocks([zone], 'f1', [2, 3]), 'f1', [], []);
  assert.equal(props[0].kind, 'fence');
  const areas = [{ blockId: 'fence', floorId: 'f1', rings },
    { blockId: 'route-only', floorId: 'f1', rings },
    { blockId: 'elsewhere', floorId: 'f2', rings }];
  assert.deepEqual(routeOnlyZones(areas, 'f1', [2, 3], props), [
    [[[3, 3], [5, 3], [5, 5], [3, 3]]],
  ]);
});

test('closed storefronts use a barrier per door, or one at the room anchor', () => {
  const block = { blockId: 'shop', targetType: 'POI', targetId: 'poi',
    floorId: null, reasonCode: 'MAINTENANCE', x: null, y: null, stops: [] };
  const spaces = [{ spaceId: 'shop-space', poiId: 'poi', anchorX: 4, anchorY: 5 }];
  const doors = [
    { spaceId: 'shop-space', x: 1, y: 2, angle: 0, width: 4 },
    { spaceId: 'shop-space', x: 6, y: 7, angle: 0, width: 1 },
  ];
  const [shop] = blockProps([block], 'f1', spaces, doors);
  assert.equal(shop.kind, 'barrier');
  assert.equal(shop.ring, null);
  assert.deepEqual(shop.barriers, [
    { x: 1, y: 3.4, angle: 0, length: 4.6 },
    { x: 6, y: 8.4, angle: 0, length: 2.9 },
  ]);
  const [withoutDoor] = blockProps([block], 'f1', spaces, []);
  assert.equal(withoutDoor.kind, 'barrier');
  assert.deepEqual(withoutDoor.barriers, [{ x: 4, y: 5, angle: 0, length: 2.9 }]);
});

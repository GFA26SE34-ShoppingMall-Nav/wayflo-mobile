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
  assert.deepEqual(props[0].center, [12, -2]);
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

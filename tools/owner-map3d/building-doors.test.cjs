const assert = require('node:assert/strict');
const { resolve } = require('node:path');
const { test } = require('node:test');
const { buildSync } = require('esbuild');

const bundle = buildSync({
  stdin: {
    contents: `export { buildingDoors } from './storefront-doors';
               export { entranceModel } from './entrance-models';`,
    resolveDir: resolve(__dirname),
  },
  bundle: true,
  write: false,
  platform: 'node',
  format: 'cjs',
  external: ['three'],
}).outputFiles[0].text;
const mod = { exports: {} };
new Function('require', 'module', 'exports', bundle)(require, mod, mod.exports);
const { buildingDoors, entranceModel } = mod.exports;

const room = (spaceId, spaceType, y, areaM2) => ({
  spaceId, spaceType, areaM2,
  geometry: { type: 'Polygon', coordinates: [[[0, y], [10, y], [10, y + 4], [0, y + 4], [0, y]]] },
});
const door = (id, a, b, spaceAId, spaceBId) => ({
  id,
  geometry: { type: 'LineString', coordinates: [a, b] },
  properties: { openingType: 'door', spaceAId, spaceBId },
});

test('published openings distinguish a merged entrance, a vestibule door and a stair exit', () => {
  const spaces = [room('vestibule', 'lobby', 0, 40), room('hall', 'corridor', 4, 200),
    room('stair', 'stair', 0), room('shop', 'shop', 8)];
  const openings = [
    door('entry-left', [1, 0], [2.2, 0], 'vestibule'),
    door('entry-right', [2.3, 0], [3.7, 0], 'vestibule'),
    door('vestibule-to-hall', [1, 4], [3, 4], 'vestibule', 'hall'),
    door('exit', [7, 0], [8.6, 0], 'stair'),
    door('storefront', [1, 8], [2, 8], 'hall', 'shop'),
    door('missing-neighbour', [5, 0], [6.5, 0], 'hall', 'unloaded'),
  ];
  const doors = buildingDoors(openings, spaces);
  assert.deepEqual(doors.map(item => item.kind).sort(), ['exit', 'inner', 'main']);
  const entrance = doors.find(item => item.kind === 'main');
  assert.equal(entrance.x, 2.35);
  assert.ok(Math.abs(entrance.width - 2.7) < 1e-9);
  assert.ok(Math.abs(entrance.angle) < 1e-9, 'outside is on the negative y side');
});

test('the mobile entrance models include the Kiosk signs on the appropriate door types', () => {
  const labels = kind => entranceModel({ kind, width: 2.6, height: 3 }, true).tall.signs.map(sign => sign.text);
  assert.deepEqual(labels('main'), ['LỐI VÀO', 'LỐI RA']);
  assert.deepEqual(labels('inner'), []);
  assert.deepEqual(labels('exit'), ['THOÁT HIỂM']);
});

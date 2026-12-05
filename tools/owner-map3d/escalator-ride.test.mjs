import assert from 'node:assert/strict';
import { test } from 'node:test';
import { escalatorRide } from './escalator-ride.mjs';
import { routePath } from './route-path.mjs';

const box = (x0, y0, x1, y1) => ({ type: 'Polygon', coordinates: [[[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]]] });
const escalator = (spaceId, geometry, at, role) => ({ spaceId, spaceType: 'escalator', geometry, landing: { at, role } });

const t2 = [
  escalator('t2-up-half', box(61.723, 17.375, 63.95, 25), [62.837, 17.375], 'board'),
  escalator('t2-down-half', box(63.95, 17.375, 66.182, 25), [65.066, 17.375], 'arrive'),
  escalator('t2-up-arrive', box(61.775, 25, 63.95, 32.625), [62.837, 32.625], 'arrive'),
  { spaceId: 't2-lobby', spaceType: 'lobby', geometry: box(40, 10, 90, 40) },
];
const t3 = [
  escalator('t3-up-full', box(61.775, 17.375, 63.95, 32.625), [62.862, 32.625], 'arrive'),
  escalator('t3-down-full', box(63.95, 17.437, 66.056, 32.657), [65.003, 32.657], 'board'),
];

test('stacked escalator ride runs between the real open ends, not the cut half on the middle floor', () => {
  assert.deepEqual(escalatorRide(t2, [62.8, 16.5], t3, [62.9, 33.5]), [[62.837, 17.375], [62.862, 32.625]]);
  assert.deepEqual(escalatorRide(t3, [65.0, 33.6], t2, [65.1, 16.5]), [[65.003, 32.657], [65.066, 17.375]]);
});

test('no landing near the entry or exit gives no ride', () => {
  assert.equal(escalatorRide(t2, [40, 12], t3, [62.9, 33.5]), null);
  assert.equal(escalatorRide(t2, [62.8, 16.5], t3.map(({ landing, ...space }) => space), [62.9, 33.5]), null);
});

test('route path climbs an escalator from its lower open end to its upper open end', () => {
  const models = [{ floorId: 'T2', elevation: 4, spaces: t2 }, { floorId: 'T3', elevation: 8, spaces: t3 }];
  const legs = [{ floorId: 'T2', points: [[53.4, 15.3], [62.8, 16.5]] }, { floorId: 'T3', points: [[62.9, 33.5], [68.2, 33.5]] }];
  assert.deepEqual(routePath(models, legs, 2, ['escalator']), [
    [53.4, 8.9, -15.3], [62.8, 8.9, -16.5], [62.837, 8.9, -17.375], [62.862, 16.9, -32.625], [62.9, 16.9, -33.5], [68.2, 16.9, -33.5],
  ]);
  assert.equal(routePath(models, legs, 2, ['elevator']).length, 4);
});

import assert from 'node:assert/strict';
import { test } from 'node:test';
import { escalatorEntrance, escalatorRide } from './escalator-ride.mjs';
import { routePath } from './route-path.mjs';
import { roundFloorRoute } from './rounded-route.mjs';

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

test('boarding ignores the arriving lane and ambiguous neighboring entrances', () => {
  const lane = (at, role) => ({spaceType:'escalator',landing:{at,role}});
  const incoming = lane([1, 1], 'arrive');
  const boarding = lane([1, 2], 'board');
  const exit = lane([5, 2], 'arrive');
  assert.deepEqual(escalatorEntrance([incoming, boarding], [1, 1.4], [exit], [5, 2]), [1, 2]);
  assert.equal(escalatorEntrance([boarding, lane([1, 2.05], 'board')], [1, 1.4], [exit], [5, 2]), null);
  assert.equal(escalatorEntrance([boarding], [1, 1.4], [lane([5, 2], 'board')], [5, 2]), null);
});

test('the route meets the same escalator lane in a straight line at both ends, up and down', () => {
  const models = [{ floorId: 'T2', elevation: 4, spaces: t2 }, { floorId: 'T3', elevation: 8, spaces: t3 }];
  const up = [{ floorId: 'T2', points: [[53.4, 15.3], [62.8, 16.5]] }, { floorId: 'T3', points: [[62.9, 33.5], [68.2, 33.5]] }];
  const down = [{ floorId: 'T3', points: [[68.2, 34], [65, 33.6]] }, { floorId: 'T2', points: [[65.1, 16.5], [70, 16.5]] }];
  for (const [legs, boarding, exit] of [
    [up, [62.837, 8.9, -17.375], [62.862, 16.9, -32.625]],
    [down, [65.003, 16.9, -32.657], [65.066, 8.9, -17.375]],
  ]) {
    const path = routePath(models, legs, 2, ['escalator']);
    assert.deepEqual(path.slice(2, 4), [boarding, exit]);
    for (const point of [path[1], path[4]]) {
      assert.ok(Math.abs((point[0] - boarding[0]) * (exit[2] - boarding[2]) -
        (point[2] - boarding[2]) * (exit[0] - boarding[0])) < 1e-9);
    }
    assert.deepEqual(path[0], [legs[0].points[0][0], boarding[1], -legs[0].points[0][1]]);
    assert.deepEqual(path.at(-1), [legs[1].points[1][0], exit[1], -legs[1].points[1][1]]);
  }
  assert.deepEqual(routePath(models, up, 2, ['elevator']), [
    [53.4, 8.9, -15.3], [62.8, 8.9, -16.5], [62.8, 16.9, -16.5], [62.9, 16.9, -33.5], [68.2, 16.9, -33.5],
  ]);
});

test('the overview preserves a real corridor turn and does not pull walking lines through a wall', () => {
  const tail = [[2, -6], [2, -1], [0.2, -1]];
  const from = { floorId: 'A', elevation: 0, spaces: [escalator('up', box(-1, 0, 1, 6), [0, 0], 'board')] };
  const to = { floorId: 'B', elevation: 4, spaces: [escalator('exit', box(-1, 0, 1, 6), [0, 6], 'arrive')] };
  const legs = [{ floorId: 'A', points: tail }, { floorId: 'B', points: [[0.8, 7], [2, 7]] }];
  const route = routePath([from, to], legs, 1, ['escalator'], roundFloorRoute);
  const boarding = route.findIndex(([x, y, z]) => x === 0 && y === 0.9 && z === 0);
  assert.ok(boarding > 3);
  assert.ok(route[boarding - 1][0] === 0 && route[boarding - 1][2] < 1);
  assert.ok(route.some(([x, y, z]) => x > 1 && x < 2 && y === 0.9 && z > 1));
  assert.ok(routePath([from, to], legs, 1, ['escalator']).some(([x, y, z]) => x === 0.8 && y === 4.9 && z === -7));

  const withColumn = { ...from, structure: { columns: { features: [{ geometry: box(0.02, -1.12, 0.09, -0.88) }] } } };
  const blocked = routePath([withColumn, to], legs, 1, ['escalator']);
  assert.ok(blocked.some(([x, y, z]) => x === 0.2 && y === 0.9 && z === 1));
  assert.deepEqual(legs[0].points, [[2, -6], [2, -1], [0.2, -1]]);
});

test('lift drops straight down at the end of the walk, then walks to the next leg start like Kiosk', () => {
  const models = [{ floorId: 'T1', elevation: 0, spaces: [] }, { floorId: 'T3', elevation: 8, spaces: [] }];
  const legs = [{ floorId: 'T3', points: [[10, 4], [20, 4]] }, { floorId: 'T1', points: [[21.5, 5], [30, 5]] }];
  const lift = [[10, 16.9, -4], [20, 16.9, -4], [20, 0.9, -4], [21.5, 0.9, -5], [30, 0.9, -5]];
  assert.deepEqual(routePath(models, legs, 2, ['elevator']), lift);
  assert.deepEqual(routePath(models, legs, 2, [], undefined,
    [{ afterLeg: 0, fromFloorId: 'T3', toFloorId: 'T1', type: 'ELEVATOR' }]), lift);
  // Không rõ loại thang: đi như thang máy (Kiosk cũng vậy).
  assert.deepEqual(routePath(models, legs, 2), lift);
  // Thang bộ giữ nét xéo nối thẳng hai chặng.
  assert.deepEqual(routePath(models, legs, 2, ['stairs']), [
    [10, 16.9, -4], [20, 16.9, -4], [21.5, 0.9, -5], [30, 0.9, -5],
  ]);
});

test('lift drop starts from the drawn (rounded) end of the walk', () => {
  const models = [{ floorId: 'A', elevation: 0, spaces: [] }, { floorId: 'B', elevation: 4, spaces: [] }];
  const legs = [{ floorId: 'A', points: [[0, 0], [5, 0]] }, { floorId: 'B', points: [[6, 0], [6, 3]] }];
  const shrink = (points) => points.map(([x, y], i) => (i === points.length - 1 ? [x - 0.5, y] : [x, y]));
  assert.deepEqual(routePath(models, legs, 1, ['elevator'], shrink), [
    [0, 0.9, -0], [4.5, 0.9, -0], [4.5, 4.9, -0], [6, 4.9, -0], [5.5, 4.9, -3],
  ]);
});

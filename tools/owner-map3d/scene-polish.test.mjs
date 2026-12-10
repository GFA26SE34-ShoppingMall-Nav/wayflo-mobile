import assert from 'node:assert/strict';
import { test } from 'node:test';
import { PerspectiveCamera, Vector3 } from 'three';
import { sceneFrame, routeFrame, cameraPose, BUILDING_SPREAD } from './scene-framing.mjs';
import { fitLabelText, labelBudget, canShowLabel } from './label-layout.mjs';
import { dimmedRouteFloors, nativeRoutes, routeOverviewFloors, verticalStepApproach } from './native-routes.mjs';

test('a transfer highlights only the real approach ending at its milestone', () => {
  const approach = [[0, 0], [0, 5], [2, 5]];
  const unrelated = [[2, 5], [3, 6], [4, 7]];
  assert.deepEqual(verticalStepApproach([unrelated, approach], [2.001, 5]), approach);
  assert.deepEqual(verticalStepApproach([unrelated], [2, 5]), []);
});
import { routePath } from './route-path.mjs';

test('route overview fits route points and floor elevations instead of a stale POI or whole footprint', () => {
  const models = [
    { floorId: '1', bounds: [-500, -500, 500, 500], elevation: 0 },
    { floorId: '3', bounds: [-500, -500, 500, 500], elevation: 8 },
  ];
  const frame = routeFrame(models, { '1': [[[10, 20], [30, 20]]], '3': [[[30, 20], [40, 50]]] }, 2.8);
  assert.deepEqual([frame.minX, frame.minY, frame.maxX, frame.maxY], [6, 16, 44, 54]);
  assert.equal(frame.topY, 8 * 2.8 + 3);
  assert.equal(frame.cx, 25);
  assert.equal(routeFrame(models, {}), null);
});

test('continuous route preserves backend order including return to the same floor', () => {
  const models = [{ floorId: 'G', elevation: 0 }, { floorId: '1', elevation: 4 }];
  const legs = [
    { floorId: 'G', points: [[0, 0], [4, 0], [4, 0]] },
    { floorId: '1', points: [[4, 0], [4, 6]] },
    { floorId: 'G', points: [[4, 6], [8, 6]] },
  ];
  assert.deepEqual(routePath(models, legs, 3), [
    [0, 0.9, -0], [4, 0.9, -0], [4, 12.9, -0], [4, 12.9, -6], [4, 0.9, -6], [8, 0.9, -6],
  ]);
  assert.equal(legs[0].points.length, 3);
  assert.equal(routePath([models[1]], [legs[1]], 3).length, 2);
});

test('whole-building route retains all floor legs; selected floor stays isolated', () => {
  const legs = [{ floorId: 'G', points: [[0, 0], [4, 4]] }, { floorId: '2', points: [[4, 4], [10, 8]] }];
  assert.deepEqual(Object.keys(nativeRoutes(null, [], legs)).sort(), ['2', 'G']);
  assert.deepEqual(nativeRoutes('2', [{ kind: 'line', points: legs[1].points }], legs), { '2': [legs[1].points] });
  assert.deepEqual(nativeRoutes(null), {});
});

test('overview dims the intermediate floor even for a direct lift, keeping the route coordinates', () => {
  const legs = [
    { floorId: '1', points: [[0, 0], [5, 5]] },
    { floorId: '2', points: [[5, 5], [5, 5]] },
    { floorId: '3', points: [[5, 5], [10, 8]] },
  ];
  const direct = [legs[0], legs[2]];
  assert.deepEqual([...routeOverviewFloors(direct)], ['1', '3']);
  assert.deepEqual([...routeOverviewFloors(legs)], ['1', '3']);
  const actualWalk = [legs[0], { floorId: '2', points: [[5, 5], [6, 5]] }, legs[2]];
  assert.deepEqual([...routeOverviewFloors(actualWalk)], ['1', '3']);
  assert.deepEqual([...routeOverviewFloors(legs, [
    { afterLeg: 0, fromFloorId: '1', toFloorId: '2', type: 'elevator' },
    { afterLeg: 1, fromFloorId: '2', toFloorId: '3', type: 'escalator' },
  ])], ['1', '3']);
  const models = [{ floorId: '1', elevation: 0 }, { floorId: '2', elevation: 4 }, { floorId: '3', elevation: 8 }];
  const endpoints = routeOverviewFloors(direct);
  assert.deepEqual([...dimmedRouteFloors(
    [...models, { floorId: '4', elevation: 12 }], endpoints, direct,
  )], ['2']);
  assert.deepEqual([...dimmedRouteFloors(models, endpoints, actualWalk)], ['2']);
  assert.deepEqual(routePath(models, actualWalk, 3).filter(point => point[1] === 12.9), [
    [5, 12.9, -5], [6, 12.9, -5],
  ]);
  assert.deepEqual(routePath(models, direct, 3), [
    [0, 0.9, -0], [5, 0.9, -5], [5, 24.9, -5], [10, 24.9, -8],
  ]);
});

const floors = [0, 4, 8, 12].map((elevation) => ({ bounds: [10, 20, 160, 120], elevation }));

test('mobile stack uses 2.8x spacing without mutating actual elevations', () => {
  const spread = BUILDING_SPREAD;
  assert.equal(spread, 2.8);
  assert.equal(floors[1].elevation, 4);
  assert.equal(sceneFrame(floors, spread).topY, 12 * 2.8 + 3);
});

test('a single upper floor is framed at its own elevation', () => {
  const frame = sceneFrame([floors[3]]);
  assert.ok(frame.midY > 12 && frame.midY < 15);
  assert.equal(frame.cx, 85);
  assert.equal(frame.cy, 70);
  const all = sceneFrame(floors);
  assert.ok(all.midY < frame.midY);
});

test('2D camera looks straight down and safely frames the selected floor', () => {
  const frame = sceneFrame([floors[2]], BUILDING_SPREAD);
  const pose = cameraPose(frame, 0.5, 42, true);
  const direction = new Vector3().fromArray(pose.position).sub(new Vector3().fromArray(pose.target)).normalize();
  assert.ok(direction.y > 0.999);
  assert.ok(Math.abs(direction.x) < 0.001);
  const camera = new PerspectiveCamera(42, 0.5, 0.1, 5000);
  camera.position.fromArray(pose.position);
  camera.lookAt(new Vector3().fromArray(pose.target));
  camera.updateMatrixWorld();
  for (const x of [frame.minX, frame.maxX]) for (const z of [-frame.maxY, -frame.minY]) {
    const p = new Vector3(x, frame.topY, z).project(camera);
    assert.ok(Math.abs(p.x) <= 0.87 && Math.abs(p.y) <= 0.93);
  }
});

for (const aspect of [0.5, 1, 1.8]) {
  test(`camera fits all bounding corners at aspect ${aspect}`, () => {
    const frame = sceneFrame(floors, BUILDING_SPREAD);
    const pose = cameraPose(frame, aspect);
    const camera = new PerspectiveCamera(42, aspect, 0.1, 5000);
    camera.position.fromArray(pose.position);
    camera.lookAt(new Vector3().fromArray(pose.target));
    camera.updateMatrixWorld();
    for (const x of [frame.minX, frame.maxX]) {
      for (const y of [frame.bottom, frame.topY]) {
        for (const z of [-frame.maxY, -frame.minY]) {
          const point = new Vector3(x, y, z).project(camera);
          // Tighter framing, still leaving safe margins around every corner.
          assert.ok(Math.abs(point.x) <= 0.87);
          assert.ok(Math.abs(point.y) <= 0.93);
          assert.ok(point.z > -1 && point.z < 1);
        }
      }
    }
  });
}

test('short labels stay intact and long Unicode labels get bounded ellipsis', () => {
  const measure = (text) => Array.from(text).length * 6;
  assert.equal(fitLabelText('Puma', measure, 118), 'Puma');
  const text = fitLabelText('Cửa hàng thời trang dành cho cả gia đình', measure, 118);
  assert.ok(text.endsWith('…'));
  assert.ok(measure(text) <= 118);
});

test('overlapping labels and excess labels are hidden; selected POI stays visible', () => {
  const kept = [[20, 20, 100, 45]];
  const overlap = [50, 25, 130, 50];
  assert.equal(canShowLabel(overlap, kept, 400, 800, 12, false), false);
  assert.equal(canShowLabel(overlap, kept, 400, 800, 12, true), true);
  assert.equal(canShowLabel([140, 60, 220, 85], kept, 400, 800, 1, false), false);
  assert.equal(canShowLabel([-200, 20, -100, 45], kept, 400, 800, 12, true), false);
  assert.equal(labelBudget(400, 800), 7);
  assert.equal(labelBudget(1200, 1000), 10);
});

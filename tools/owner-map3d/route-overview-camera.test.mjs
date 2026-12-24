import assert from "node:assert/strict";
import { test } from "node:test";
import { PerspectiveCamera, Vector3 } from "three";
import { BUILDING_SPREAD, cameraPose, routeFrame, routeOverviewElevation } from "./scene-framing.mjs";
import { cameraLimits } from "./camera-limits.mjs";

// WayFlo Mall, Nike (Tầng 1) -> CGV (Tầng 3): three stacked floors with the same footprint.
const building = [0, 5, 10].map((elevation, index) => ({
  floorId: `L${index + 1}`, elevation, bounds: [0, 0, 120, 60],
}));
const routes = {
  L1: [[[82, 20], [82.8, 20], [82.6, 14.96], [63.3, 14.6], [62.8, 16.5]]],
  L2: [[[60, 18], [70, 18], [72, 25]]],
  L3: [[[70, 30], [75, 35], [78, 38]]],
};
const elevationOf = (pose) => {
  const offset = new Vector3(...pose.position).sub(new Vector3(...pose.target));
  return Math.atan2(offset.y, Math.hypot(offset.x, offset.z)) * 180 / Math.PI;
};

test("a route over several floors is overviewed from low on the side", () => {
  const frame = routeFrame(building, routes, BUILDING_SPREAD);
  assert.equal(frame.routeFloors, 3);
  const pose = cameraPose(frame, 392 / 643, 42);
  assert.ok(Math.abs(elevationOf(pose) - routeOverviewElevation) < 0.01);
});

test("from the overview, the route on the lowest floor is not under the top floor", () => {
  const frame = routeFrame(building, routes, BUILDING_SPREAD);
  const pose = cameraPose(frame, 392 / 643, 42);
  const eye = new Vector3(...pose.position);
  const topHeight = 10 * BUILDING_SPREAD;
  for (const [x, y] of routes.L1[0]) {
    const point = new Vector3(x, 0.95, -y);
    const t = (topHeight - point.y) / (eye.y - point.y);
    const crossing = point.clone().lerp(eye, t);
    const underTop = crossing.x >= 0 && crossing.x <= 120 && -crossing.z >= 0 && -crossing.z <= 60;
    assert.ok(!underTop, `top floor slab hides (${x}, ${y})`);
  }
});

test("a route on one floor keeps the usual steep overview", () => {
  const frame = routeFrame(building, { L1: routes.L1 }, BUILDING_SPREAD);
  assert.equal(frame.routeFloors, 1);
  assert.ok(elevationOf(cameraPose(frame, 392 / 643, 42)) > 35);
});

test("portrait overview fits every leg on the selected floor", () => {
  const floor = building[2];
  const floorRoute = {
    L3: [[[6, 10], [6, 36], [60, 36]], [[60, 36], [106, 36], [106, 45]]],
  };
  const aspect = 390 / 541;
  const frame = routeFrame([floor], floorRoute, BUILDING_SPREAD);
  const pose = cameraPose(frame, aspect);
  const camera = new PerspectiveCamera(42, aspect, .1, 1000);
  camera.position.fromArray(pose.position);
  camera.lookAt(new Vector3(...pose.target));
  camera.updateMatrixWorld();
  for (const [x, y] of floorRoute.L3.flat()) {
    const point = new Vector3(x, floor.elevation * BUILDING_SPREAD + .95, -y).project(camera);
    assert.ok(Math.abs(point.x) < .9 && Math.abs(point.y) < .9, `clipped point (${x}, ${y})`);
  }
});

test("the orbit zoom limit leaves room for the low overview", () => {
  const frame = routeFrame(building, routes, BUILDING_SPREAD);
  const pose = cameraPose(frame, 392 / 643, 42);
  const distance = new Vector3(...pose.position).distanceTo(new Vector3(...pose.target));
  const { sceneFrame } = { sceneFrame: (models) => routeFrame(models, Object.fromEntries(models.map(m => [m.floorId, [[[0, 0], [120, 60]]]])), BUILDING_SPREAD) };
  const limits = cameraLimits(sceneFrame(building), 392 / 643, 42);
  assert.ok(distance <= limits.maxDistance, `${distance} > ${limits.maxDistance}`);
});

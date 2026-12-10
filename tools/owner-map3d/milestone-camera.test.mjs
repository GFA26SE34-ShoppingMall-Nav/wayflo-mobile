import assert from "node:assert/strict";
import { test } from "node:test";
import { PerspectiveCamera, Vector3 } from "three";
import { milestoneCameraPose, milestoneDirection, milestoneLabelY } from "./milestone-camera.mjs";

test("portrait and shallow map viewports frame the person and the next turn together", () => {
  const at = [100, 200];
  const elevation = 18;
  const points = [at, [102, 200], [102, 203], [102, 245]];
  for (const aspect of [0.45, 0.75, 1.6]) {
    const camera = new PerspectiveCamera(42, aspect, 0.1, 300);
    const { target, offset } = milestoneCameraPose({
      at, elevation, points, direction: [1, 0], aspect, fov: camera.fov,
    });
    camera.position.copy(target).add(offset);
    camera.lookAt(target);
    camera.updateMatrixWorld();
    for (const point of [
      [100, elevation, -200],
      [100, elevation + milestoneLabelY, -200],
      [102, elevation + 0.95, -200],
      [102, elevation + 0.95, -203],
    ]) {
      const projected = new Vector3(...point).project(camera);
      assert.ok(Math.abs(projected.x) < 0.8 && Math.abs(projected.y) < 0.8);
    }
    assert.ok(camera.position.x < at[0] && camera.position.y > elevation);
  }
});

test("a short turn follows the outgoing leg and a transfer uses the approach on its own floor", () => {
  const at = [8, 5];
  const legs = [
    { floorId: "G", points: [[8, 1], at] },
    { floorId: "1", points: [[3, 5], at] },
  ];
  const outgoing = milestoneDirection(at, [at, at, [8, 3]], legs, "1");
  const approach = milestoneDirection(at, [], legs, "G");
  assert.ok(outgoing[0] === 0 && outgoing[1] === -1);
  assert.ok(approach[0] === 0 && approach[1] === 1);
  assert.equal(milestoneDirection(at, [], legs, "2"), null);
});

test("a short step still leaves room to see the surrounding corridor", () => {
  const { target, offset } = milestoneCameraPose({
    at: [0, 0], elevation: 0, points: [[0, 0], [1, 0]],
    direction: [1, 0], aspect: 0.65, fov: 42,
  });
  assert.ok(offset.length() >= 14);
  assert.ok(offset.y < -offset.x);
  assert.ok(target.x > 0);
});

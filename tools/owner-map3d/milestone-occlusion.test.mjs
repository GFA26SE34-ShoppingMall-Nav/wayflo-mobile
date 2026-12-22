import assert from "node:assert/strict";
import { test } from "node:test";
import { Vector3 } from "three";
import { milestoneCameraPose, milestoneDirection } from "./milestone-camera.mjs";
import { floorOccluders, sightBlocked } from "./milestone-occlusion.mjs";

const polygon = (rings, properties) => ({ type: "Feature", geometry: { type: "Polygon", coordinates: rings }, properties });

// WayFlo Mall Tầng 1, read from the live scene on a Redmi Note 8 (route Nike -> CGV, step 1 "Ra khỏi Nike, rẽ phải
// tại Hasaki, đi 6 m"). Masonry outlines a row of 12 x 8 m shops; Nike's front (x = 82) is glass with an open
// doorway at y 18..22, and Nike's room reaches into that doorway, so its roof covers the milestone point.
const masonry = polygon([[[82, 32.1], [82, 31.9], [70.1, 31.9], [70.1, 24.1], [82, 24.1], [82, 23.9], [70.1, 23.9],
  [70.1, 16.1], [82, 16.1], [82, 15.9], [70, 15.9], [69.9, 16], [69.9, 32], [70, 32.1], [82, 32.1]]],
{ material: "masonry", z0M: 0, z1M: 4 });
const glassNorth = polygon([[[81.97, 22], [82.03, 22], [82.03, 26], [81.97, 26], [81.97, 22]]], { material: "glass", z0M: 0, z1M: 4 });
const glassSouth = polygon([[[81.97, 16], [82.03, 16], [82.03, 18], [81.97, 18], [81.97, 16]]], { material: "glass", z0M: 0, z1M: 4 });
const nikeRoom = {
  geometry: { type: "Polygon", coordinates: [
    [[70.1, 23.9], [81.93, 23.9], [81.93, 23.5], [81.965, 23.5], [81.965, 22], [82.04, 22], [82.04, 18], [81.965, 18],
      [81.965, 16.1], [70.1, 16.1], [70.1, 23.9]],
    [[76.334, 20.334], [75.666, 20.334], [75.666, 19.666], [76.334, 19.666], [76.334, 20.334]],
  ] },
};
const floor = { structure: { solids: { features: [masonry, glassNorth, glassSouth] }, columns: { features: [] } } };
const occluders = floorOccluders(floor, [nikeRoom]);
const blocked = (eye, point) => sightBlocked(occluders, 0, eye, point);

const at = [82, 20];
const points = [at, [82.8, 20], [82.6, 14.96]];
const aspect = 392.36 / 642.9;
const body = [new Vector3(82, 1, -20), new Vector3(82, 1.75, -20), new Vector3(82, 2.35, -20)];
const direction = milestoneDirection(at, points, [{ floorId: "1", points }], "1");

test("the shop roof hides a visitor in its doorway from straight behind (device pose)", () => {
  // The original camera position captured on the device, independent of future framing changes.
  const eye = new Vector3(71.33, 12.59, -17.9);
  assert.ok(body.every((point) => blocked(eye, point)));
});

test("the milestone camera swings to a view where the visitor in the doorway is seen", () => {
  const { target, offset } = milestoneCameraPose({ at, elevation: 0, points, direction, aspect, fov: 42, blocked });
  const eye = target.clone().add(offset);
  for (const point of body) assert.ok(!blocked(eye, point), `roof or wall hides ${point.toArray()}`);
  assert.ok(eye.x > 82, "looks in from the corridor side of the shop front");
  assert.ok(eye.y > 2, "stays above head height");
});

test("an open corridor keeps the usual view from behind", () => {
  const corridor = [[90, 20], [90, 15], [90, 5]];
  const heading = milestoneDirection(corridor[0], corridor, [], "1");
  const options = { at: corridor[0], elevation: 0, points: corridor, direction: heading, aspect, fov: 42 };
  const plain = milestoneCameraPose(options);
  const checked = milestoneCameraPose({ ...options, blocked });
  assert.deepEqual(checked.offset.toArray(), plain.offset.toArray());
});

test("glass and walls below the sight line never block", () => {
  const low = floorOccluders({ structure: { solids: { features: [
    polygon([[[0, 0], [10, 0], [10, 0.2], [0, 0.2], [0, 0]]], { z0M: 0, z1M: 0.5 }),
    polygon([[[0, 2], [10, 2], [10, 2.2], [0, 2.2], [0, 2]]], { material: "glass" }),
  ] }, columns: { features: [] } } });
  assert.equal(sightBlocked(low, 0, new Vector3(5, 1.5, 5), new Vector3(5, 1.5, -5)), false);
});

import assert from "node:assert/strict";
import test from "node:test";
import { roundFloorRoute, roundFloorStep, roundRouteCorners } from "./rounded-route.mjs";

test("a tight turn rounds within its adjoining segments and keeps the endpoints", () => {
  const route = [[0, 0, 2], [1, 0, 2], [1, 0, 2], [1, 0.2, 2]];
  const rounded = roundRouteCorners(route, 2);
  assert.deepEqual(rounded[0], route[0]);
  assert.deepEqual(rounded.at(-1), route.at(-1));
  assert.ok(rounded.some(([x, y]) => x < 1 && y > 0));
  assert.ok(rounded.every(([x, y, z]) => x >= 0 && x <= 1 && y >= 0 && y <= 0.2 && z === 2));
  assert.ok(!rounded.some(([x, y]) => x === 1 && y === 0));
});

test("straight lines, reversals and escalator landings retain their vertices", () => {
  const straight = [[0, 0, 0], [1, 0, 0], [2, 0, 0]];
  const reversal = [[0, 0, 0], [1, 0, 0], [0.5, 0, 0]];
  const escalator = [[0, 0, 0], [1, 0, 0], [3, 0, 2], [3, 2, 2]];
  assert.deepEqual(roundRouteCorners(straight, 2), straight);
  assert.deepEqual(roundRouteCorners(reversal, 2), reversal);
  assert.deepEqual(roundRouteCorners(escalator, 2), escalator);
});

test("a wall inside the cut keeps the original corner while an open aisle rounds", () => {
  const path = [[0, 0], [4, 0], [4, 3]];
  const floor = (z0M) => ({
    structure: {
      solids: { features: [{
        properties: { z0M, z1M: 3 },
        geometry: {
          type: "Polygon",
          coordinates: [[[3.65, 0.1], [3.85, 0.1], [3.85, 0.3], [3.65, 0.3], [3.65, 0.1]]],
        },
      }] },
      columns: { features: [] },
    },
  });
  assert.deepEqual(roundFloorRoute(path, floor(0)), path);
  assert.ok(roundFloorRoute(path, floor(2)).length > path.length);
});

test("the highlighted steps share the base line's curve at their boundary", () => {
  const floor = { structure: { solids: { features: [] }, columns: { features: [] } } };
  const line = [[0, 0], [4, 0], [4, 0], [4, 3]];
  const first = roundFloorStep(line.slice(0, 3), [line], floor);
  const second = roundFloorStep(line.slice(2), [line], floor);
  assert.deepEqual(first.at(-1), second[0]);
  assert.notDeepEqual(first.at(-1), [4, 0]);
  assert.deepEqual([...first, ...second.slice(1)], roundFloorRoute(line, floor));
});

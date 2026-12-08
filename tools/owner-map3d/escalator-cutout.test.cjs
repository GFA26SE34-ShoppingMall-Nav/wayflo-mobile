const assert = require("node:assert/strict");
const { test } = require("node:test");
const { buildSync } = require("esbuild");
const { join } = require("node:path");
const compiled = buildSync({
  entryPoints: [join(__dirname, "interior-display.ts")],
  bundle: true, write: false, platform: "node", format: "cjs",
}).outputFiles[0].text;
const subject = { exports: {} };
new Function("require", "module", "exports", compiled)(require, subject, subject.exports);
const { escalatorCutoutEdges } = subject.exports;

const rect = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]];
const space = (spaceType, ...coordinates) => ({ spaceType, geometry: { type: "Polygon", coordinates } });
const hole = rect(1, 1, 9, 4);
const corridor = space("corridor", rect(0, 0, 20, 10), hole, rect(12, 1, 16, 4));
const escalator = space("escalator", rect(2, 2, 8, 3));

test("escalator cutout guards its two sides and leaves both ends clear", () => {
  assert.deepEqual(escalatorCutoutEdges([corridor, escalator]), [
    [[1, 1], [9, 1]], [[9, 4], [1, 4]],
  ]);
  assert.deepEqual(escalatorCutoutEdges([corridor, escalator, space("void", hole)]), []);
  assert.deepEqual(escalatorCutoutEdges([corridor], [escalator]), escalatorCutoutEdges([corridor, escalator]));
});

test("a terminal landing closes the opposite end and leaves the exit open", () => {
  const top = { ...escalator, landingAtTop: true, landing: { at: [9, 2.5] } };
  const edges = escalatorCutoutEdges([corridor, top]);
  assert.ok(edges.some(edge => edge.every(([x]) => x === 1)));
  assert.ok(!edges.some(edge => edge.every(([x]) => x === 9)));
  const reverse = { ...top, landing: { at: [1, 2.5] } };
  assert.ok(escalatorCutoutEdges([corridor, reverse]).some(edge => edge.every(([x]) => x === 9)));
  assert.equal(escalatorCutoutEdges([corridor, top, escalator]).length, 2);
  assert.equal(escalatorCutoutEdges([corridor, { ...top, landing: { at: [5, 2.5] } }]).length, 2);
});

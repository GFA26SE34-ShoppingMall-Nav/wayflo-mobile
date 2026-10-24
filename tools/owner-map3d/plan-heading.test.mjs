import assert from 'node:assert/strict';
import { test } from 'node:test';
import { angleDelta, routeHeading, unrotate } from './plan-heading.mjs';

test('outgoing direction points up for all cardinal directions', () => {
  for (const [x,y] of [[1,0],[-1,0],[0,1],[0,-1]]) {
    const angle = routeHeading([[0,0],[0,0],[x,y]]);
    const sx = x*Math.cos(angle) + y*Math.sin(angle);
    const sy = x*Math.sin(angle) - y*Math.cos(angle);
    assert.ok(Math.abs(sx) < 1e-9);
    assert.ok(sy < 0);
  }
});
test('turn crosses wrap by shortest arc and ignores zero-length route', () => {
  assert.ok(Math.abs(angleDelta(Math.PI-.1, -Math.PI+.1)-.2) < 1e-9);
  assert.equal(routeHeading([[1,1],[1,1]]), null);
  assert.equal(routeHeading([]), null);
});
test('drag screen delta converts into rotated map coordinates', () => {
  const [x,y] = unrotate(10,0,Math.PI/2);
  assert.ok(Math.abs(x) < 1e-9);
  assert.ok(Math.abs(y+10) < 1e-9);
});

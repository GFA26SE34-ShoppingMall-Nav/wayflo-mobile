import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Vector3 } from 'three';
import { createRouteTrail, routePointAt, routeStrokeGeometry } from './route-reveal.mjs';
import { roundRouteCorners } from './rounded-route.mjs';

test('a short rounded bend after a long straight joins adjacent rings of the route mesh', () => {
  const trail = createRouteTrail(roundRouteCorners([[0, 0, 0], [70, 0, 0], [70, 0, 0.15], [71, 0, 0.15]]));
  const mesh = routeStrokeGeometry(trail);
  const position = mesh.getAttribute('position');
  const normal = mesh.getAttribute('normal');
  const uv = mesh.getAttribute('uv');
  const ringSize = mesh.parameters.radialSegments + 1;
  const center = new Vector3();
  const radial = new Vector3();
  assert.equal(position.count, trail.points.length * ringSize);
  for (const [i, point] of trail.points.entries()) {
    const vertex = i * ringSize;
    center.fromBufferAttribute(position, vertex).sub(radial.fromBufferAttribute(normal, vertex));
    assert.ok(center.distanceTo(new Vector3(...point)) < 1e-5);
    assert.ok(Math.abs(uv.getX(vertex) - trail.lengths[i] / trail.total) < 1e-6);
  }
  for (let ring = 1; ring < trail.points.length; ring++) {
    const firstTriangle = (ring - 1) * mesh.parameters.radialSegments * 6;
    const rings = new Set(Array.from({length: 3}, (_, i) => Math.floor(mesh.index.getX(firstTriangle + i) / ringSize)));
    assert.deepEqual(rings, new Set([ring - 1, ring]));
  }
});

test('the white dot traverses the same distance as the shader through turns and a floor transfer', () => {
  const trail = createRouteTrail([[0, 0, 0], [2, 0, 0], [2, 0, 0], [2, 0, 3], [2, 4, 3]]);
  assert.deepEqual(trail.lengths, [0, 2, 5, 9]);
  assert.equal(createRouteTrail([[1, 0, 2], [1, 0, 2]]), null);
  assert.deepEqual(routePointAt(trail, 4).toArray(), [2, 0, 2]);
  assert.deepEqual(routePointAt(trail, 7).toArray(), [2, 2, 3]);
  assert.deepEqual(routePointAt(trail, 9).toArray(), [2, 4, 3]);
  assert.deepEqual(routePointAt(trail, 0).toArray(), [0, 0, 0]);
});

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { cameraLimits } from './camera-limits.mjs';
import { sceneFrame, cameraPose } from './scene-framing.mjs';

test('zoom-out limit keeps the full building fit and only 8% extra distance', () => {
  for (const floors of [[0], [32], [0, 8, 16, 24]]) {
    for (const scale of [0.25, 1, 5]) {
      const frame = sceneFrame(floors.map(e => ({bounds: [100, 200, 100 + 80*scale, 200 + 40*scale], elevation: e*scale})), 2.8);
      for (const aspect of [0.5, 1, 2]) for (const flat of [false, true]) {
        const fit = (pose) => Math.hypot(...pose.position.map((n, i) => n - pose.target[i]));
        // Several floors may also be fitted from the low route overview.
        const distance = Math.max(fit(cameraPose(frame, aspect, 42, flat)),
          floors.length > 1 && !flat ? fit(cameraPose({ ...frame, routeFloors: 2 }, aspect, 42, flat)) : 0);
        const limits = cameraLimits(frame, aspect, 42, flat);
        assert.ok(distance <= limits.maxDistance);
        assert.ok(limits.maxDistance <= distance * 1.080001);
        assert.deepEqual(limits.center, [frame.cx, frame.midY, -frame.cy]);
        assert.equal(limits.minDistance, 0.3);
      }
    }
  }
});

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { detailedDoors } from './door-detail.mjs';

test('overview defers detailed doors and close zoom enables them', () => {
  assert.equal(detailedDoors(200, 60, false), false);
  assert.equal(detailedDoors(45, 60, false), true);
  assert.equal(detailedDoors(200, undefined, false), true);
});
test('pinching around the threshold preserves the current level', () => {
  assert.equal(detailedDoors(60, 60, true), true);
  assert.equal(detailedDoors(60, 60, false), false);
  assert.equal(detailedDoors(75, 60, true), false);
});

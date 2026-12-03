import test from 'node:test';
import assert from 'node:assert/strict';
import { isRestroom, restroomIcon } from './restroom-label.mjs';

test('restroom labels support room type and amenity without requiring a POI', () => {
  assert.equal(isRestroom({ spaceType: 'restroom' }), true);
  assert.equal(isRestroom({ spaceType: 'room', amenityKind: 'RESTROOM' }), true);
  assert.equal(isRestroom({ spaceType: 'room', amenityKind: 'ATM' }), false);
  assert.equal(isRestroom({}), false);
  assert.ok(decodeURIComponent(restroomIcon).includes('<svg'));
});

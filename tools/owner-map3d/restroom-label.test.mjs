import test from 'node:test';
import assert from 'node:assert/strict';
import { isRestroom, restroomIcon, restroomLabel } from './restroom-label.mjs';

test('restroom labels support room type and amenity without requiring a POI', () => {
  assert.equal(isRestroom({ spaceType: 'restroom' }), true);
  assert.equal(isRestroom({ spaceType: 'room', amenityKind: 'RESTROOM' }), true);
  assert.equal(isRestroom({ spaceType: 'room', amenityKind: 'ATM' }), false);
  assert.equal(isRestroom({}), false);
  assert.ok(decodeURIComponent(restroomIcon).includes('<svg'));
});

test('explicit amenity overrides drawing classification and accessible WC is included', () => {
  assert.equal(isRestroom({spaceType:'room', amenityKind:'ACCESSIBLE_RESTROOM'}), true);
  assert.equal(isRestroom({spaceType:'restroom', amenityKind:'NONE'}), false);
  assert.equal(isRestroom({spaceType:'restroom', amenityKind:'ATM'}), false);
  assert.equal(isRestroom({category:'restroom'}), true);
  assert.equal(restroomLabel({amenityName:'  WC khu B  ', poiName:'POI'}), 'WC khu B');
  assert.equal(restroomLabel({amenityName:' ', poiName:'WC nam'}), 'WC nam');
  assert.equal(restroomLabel({amenityKind:'ACCESSIBLE_RESTROOM'}), 'Nhà vệ sinh người khuyết tật');
});

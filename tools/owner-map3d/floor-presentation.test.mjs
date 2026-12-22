import assert from 'node:assert/strict';
import { test } from 'node:test';
import { floorPresentation } from './floor-presentation.mjs';

const floors = ['ground', 'first', 'second'];

test('overview hides floor badges and never picks a POI floor implicitly', () => {
  for (const floor of floors) {
    assert.deepEqual(floorPresentation(floor, null), {
      showFloorLabel: false, showPois: false,
    });
  }
});

test('each selected floor exclusively owns POI labels', () => {
  for (const selected of floors) {
    const states = floors.map(floor => floorPresentation(floor, selected));
    assert.equal(states.filter(state => state.showPois).length, 1);
    assert.equal(states.some(state => state.showFloorLabel), false);
  }
});

test('switching back to overview removes all POI labels', () => {
  const sequence = [null, 'first', 'second', null];
  assert.deepEqual(sequence.map(selected => floors.filter(floor =>
    floorPresentation(floor, selected).showPois)), [[], ['first'], ['second'], []]);
});

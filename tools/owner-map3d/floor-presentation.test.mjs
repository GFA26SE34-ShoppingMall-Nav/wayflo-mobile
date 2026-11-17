import assert from 'node:assert/strict';
import { test } from 'node:test';
import { floorPresentation, overviewRouteFloors } from './floor-presentation.mjs';

const floors = ['ground', 'first', 'second'];

test('overview hides floor badges and never picks a POI floor implicitly', () => {
  for (const floor of floors) {
    assert.deepEqual(floorPresentation(floor, null), {
      showFloorLabel: false, showPois: false, dimmed: false,
    });
  }
});

test('each selected floor exclusively owns POI labels; all others are dimmed', () => {
  for (const selected of floors) {
    const states = floors.map(floor => floorPresentation(floor, selected));
    assert.equal(states.filter(state => state.showPois).length, 1);
    assert.equal(states.filter(state => state.dimmed).length, 2);
    assert.equal(states.some(state => state.showFloorLabel), false);
    assert.equal(states[floors.indexOf(selected)].dimmed, false);
  }
});

test('switching back to overview removes all POI labels', () => {
  const sequence = [null, 'first', 'second', null];
  assert.deepEqual(sequence.map(selected => floors.filter(floor =>
    floorPresentation(floor, selected).showPois)), [[], ['first'], ['second'], []]);
});

test('multi-floor overview retains endpoints and transfers, skipping empty or hidden legs', () => {
  const visible = floors.map(floorId => ({ floorId }));
  const start = { floorId: 'ground', points: [[1, 2]] };
  const end = { floorId: 'second', points: [[4, 6], [7, 9]] };
  const empty = { floorId: 'first', points: [] };
  const hidden = { floorId: 'hidden', points: [[3, 4]] };

  assert.deepEqual(overviewRouteFloors(visible, [start, empty, hidden, end]),
    new Set(['ground', 'second']));
  assert.equal(overviewRouteFloors(visible, [start, empty, hidden, start]), null);
  assert.equal(overviewRouteFloors(visible), null);
});

import test from 'node:test';
import assert from 'node:assert/strict';
import { canRenderEscalator, fallbackFixtures } from './escalator-visibility.mjs';

const connected = { id: 'lower', kind: 'escalator' };
const unconnected = { id: 'upper', kind: 'escalator' };
const items = [connected, unconnected];

test('loading the detailed model never removes an escalator with no upper connection', () => {
  const rises = { lower: 8.8 };
  assert.deepEqual(fallbackFixtures(items, rises, false, false), items);
  assert.deepEqual(fallbackFixtures(items, rises, false, true), [unconnected]);
  const detailed = items.filter(item => canRenderEscalator(item, rises));
  const fallback = fallbackFixtures(items, rises, false, true);
  assert.deepEqual([...detailed, ...fallback], items);
});

test('missing, zero, negative and invalid rises retain the existing fixture', () => {
  for (const rise of [undefined, null, 0, -4, NaN, Infinity, '4']) {
    assert.deepEqual(fallbackFixtures([connected], { lower: rise }, false, true), [connected]);
  }
});

test('isolating a floor keeps models for valid connections and fallbacks for the rest', () => {
  assert.deepEqual(fallbackFixtures(items, {}, false, true), items);
  assert.deepEqual(fallbackFixtures(items, { lower: 4 }, false, true), [unconnected]);
});

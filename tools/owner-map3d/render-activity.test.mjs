import { test } from 'node:test';
import assert from 'node:assert/strict';
import { renderLoopForVisibility } from './render-activity.mjs';

test('covered map stays paused after Canvas reapplies demand or animation props', () => {
  for (const current of ['demand', 'always', 'never']) {
    assert.equal(renderLoopForVisibility(false, current), 'never');
  }
});
test('uncovering resumes demand rendering and preserves active tours', () => {
  assert.equal(renderLoopForVisibility(true, 'never'), 'demand');
  assert.equal(renderLoopForVisibility(true, 'demand'), 'demand');
  assert.equal(renderLoopForVisibility(true, 'always'), 'always');
});
